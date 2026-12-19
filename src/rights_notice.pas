unit rights_notice;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, fpjson, tgtypes, tgsendertypes, adminhelper_orm, telegram_failures
  ;

type
  { Everything one failed action turn needs reported: the chat and the
    target, what failed, and whom to answer }
  TRightsFailure = record
    { The chat the action was attempted in }
    Chat: Int64;
    { The user the action targeted }
    User: Int64;
    { The message the action targeted; 0 when none }
    MessageID: Integer;
    { What failed }
    Causes: TNotifyCauses;
    { The user whose press or report triggered the action; 0 for the
      preventive branches of incoming updates, where nobody pressed }
    Presser: Int64;
    { The callback to answer with an alert; empty when the action came from
      a report or a command instead of a press }
    CallbackID: String;
  end;

{ The Error record after a failed ban or delete: the library logs its own
  "Error request [method]" line without the chat, so nothing in the log ties
  the failure to the group it hit. This line sits right after the failed
  call and carries the chat, the target, the classified cause and - for the
  causes the classifier cannot name - the raw error text }
procedure LogActionFailure(aBot: TTelegramSender; aAction: TBotAction; aChat, aUser: Int64;
  aMessageID: Integer; aCause: TNotifyCause);

{ Assembles the failure record for ReportActionFailure }
function NewFailure(aChat, aUser: Int64; aMessageID: Integer; aCauses: TNotifyCauses;
  aPresser: Int64; const aCallbackID: String): TRightsFailure;

{ The presser's answer to a failure he triggered: an alert on the callback
  he pressed, a private message when his report or command triggered the
  action instead. Only a moderator of the chat hears it: the check repeats
  the handlers' own because the machinery runs deeper than every press }
procedure ReportActionFailure(aBot: TTelegramSender; aORM: TBotORM; const aFailure: TRightsFailure);

{ Removes the expired notice of the chat: Telegram lets a bot delete its own
  messages without any rights, so the lazy sweep needs none. Called on the
  chat's own events - the incoming messages are its timer }
procedure SweepStaleNotice(aBot: TTelegramSender; aChat: Int64);

{ Drops the stored notice without touching Telegram: the Hide press and the
  sweep have removed the message already, and a hidden notice reopens the
  window }
procedure ForgetNotice(aChat: Int64);

resourcestring
  { The alert the non-moderator pressers of the Hide entry read }
  _sFbModsOnly = 'Moderators only';

implementation

uses
  adminhelper_conf, telegram_cmn
  ;

resourcestring
  _sFbNoDelete = 'The bot lacks the admin right to delete messages. Grant it in the admin rights';
  _sFbNoRestrict = 'The bot lacks the admin right to restrict members. Grant it in the admin rights';
  _sFbNoRights = 'The bot lacks the admin rights: restricting members, deleting messages. '+
    'Grant them in the admin rights';
  _sFbTooOld = 'The message is older than 48 hours, Telegram forbids deleting it';
  _sBtnHide = 'Hide';
  _sGrpNoRights = 'The bot lacks the administrator rights (message deletion, member restriction) '+
    '— spam in this chat is not being stopped. Grant the rights or hide this notice';
  _sSvcNoRights = '[%s]: the bot lacks the administrator rights (message deletion, member restriction) '+
    '— spam is not being stopped';

const
  _ActionNames: array[TBotAction] of String = ('Ban', 'Delete', 'GetChat');

type
  { The group notice in flight: one per chat, the id lets the sweep and the
    Hide press delete it, the stamp throttles the window }
  TNoticeEntry = record
    Chat: Int64;
    MessageID: Integer;
    At: TDateTime;
  end;

  { The fallback copy's own window per chat: when the group cannot be
    written to, the service admin still hears of it, once per NoticeHours }
  TFallbackEntry = record
    Chat: Int64;
    At: TDateTime;
  end;

  { The resolved group names: getChat runs once per chat per process }
  TTitleEntry = record
    Chat: Int64;
    Title: String;
  end;

var
  { The state survives single requests - the router creates a TAdminHelper
    per update - and dies with the process: after a restart the first
    failure posts a fresh notice, the stale one hides after its window }
  _Notices: array of TNoticeEntry;
  _Fallback: array of TFallbackEntry;
  _Titles: array of TTitleEntry;
  _NoticesLock: TRTLCriticalSection;

{ The missing rights and the expired message get their own sentences: both
  can come out of a single verdict, and the too-old one is no fault of the
  bot's rights }
function FeedbackText(aCauses: TNotifyCauses): String;
var
  aRights: TNotifyCauses;
begin
  Result:=EmptyStr;
  aRights:=aCauses*[nrNoRestrict, nrNoDelete];
  if aRights<>[] then
  begin
    if (nrNoRestrict in aRights) and (nrNoDelete in aRights) then
      Result:=_sFbNoRights
    else
      if nrNoRestrict in aRights then
        Result:=_sFbNoRestrict
      else
        Result:=_sFbNoDelete;
    if nrDeleteTooOld in aCauses then
      Result+=LineEnding+_sFbTooOld;
  end
  else
    if nrDeleteTooOld in aCauses then
      Result:=_sFbTooOld;
end;

{ The message the last successful send created: fp-telegram keeps the API's
  response object until the next request }
function SentMessageID(aBot: TTelegramSender): Integer;
begin
  Result:=0;
  if Assigned(aBot.JSONResponse) and (aBot.JSONResponse.JSONType=jtObject) then
    Result:=TJSONObject(aBot.JSONResponse).Get('message_id', 0);
end;

{ The stored notice of the chat, or -1; the caller holds the lock }
function FindNotice(aChat: Int64): Integer;
var
  I: Integer;
begin
  Result:=-1;
  for I:=0 to High(_Notices) do
    if _Notices[I].Chat=aChat then
      Exit(I);
end;

procedure SweepStaleNotice(aBot: TTelegramSender; aChat: Int64);
var
  aMessageID: Integer;
  aIdx: Integer;
begin
  aMessageID:=0;
  EnterCriticalSection(_NoticesLock);
  try
    aIdx:=FindNotice(aChat);
    if aIdx>=0 then
      if (Now-_Notices[aIdx].At)>=Conf.NoticeHours/24 then
      begin
        aMessageID:=_Notices[aIdx].MessageID;
        Delete(_Notices, aIdx, 1);
      end;
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
  if aMessageID<>0 then
    { The bot may delete its own messages in a group without any rights, so
      a refusal here means the message is long gone: logged, not retried }
    if not aBot.deleteMessage(aChat, aMessageID) then
      aBot.Logger.Error(Format('Notice cleanup failed: chat #%d, message #%d: %s',
        [aChat, aMessageID, aBot.LastErrorDescription]));
end;

procedure ForgetNotice(aChat: Int64);
var
  aIdx: Integer;
begin
  EnterCriticalSection(_NoticesLock);
  try
    aIdx:=FindNotice(aChat);
    if aIdx>=0 then
      Delete(_Notices, aIdx, 1);
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
end;

{ The group's name for the service copy: getChat once per chat, cached for
  the process - titles rarely change; the id names the chat where even
  getChat fails }
function ChatTitle(aBot: TTelegramSender; aChat: Int64): String;
var
  aChatObj: TTelegramChatObj;
  I: Integer;
begin
  Result:=EmptyStr;
  EnterCriticalSection(_NoticesLock);
  try
    for I:=0 to High(_Titles) do
      if _Titles[I].Chat=aChat then
        Exit(_Titles[I].Title);
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
  aChatObj:=nil;
  if aBot.getChat(aChat, aChatObj) then
    try
      Result:=aChatObj.Title;
      if Result.IsEmpty then
        Result:='@'+aChatObj.Username;
    finally
      aChatObj.Free;
    end;
  if Result.IsEmpty then
    Result:='#'+aChat.ToString;
  EnterCriticalSection(_NoticesLock);
  try
    SetLength(_Titles, Length(_Titles)+1);
    _Titles[High(_Titles)].Chat:=aChat;
    _Titles[High(_Titles)].Title:=Result;
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
end;

{ True when the fallback copy for the chat went out inside its window }
function FallbackThrottled(aChat: Int64): Boolean;
var
  I: Integer;
begin
  Result:=False;
  EnterCriticalSection(_NoticesLock);
  try
    for I:=0 to High(_Fallback) do
      if (_Fallback[I].Chat=aChat) and ((Now-_Fallback[I].At)<Conf.NoticeHours/24) then
        Exit(True);
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
end;

procedure StoreFallback(aChat: Int64);
begin
  EnterCriticalSection(_NoticesLock);
  try
    SetLength(_Fallback, Length(_Fallback)+1);
    _Fallback[High(_Fallback)].Chat:=aChat;
    _Fallback[High(_Fallback)].At:=Now;
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
end;

{ The compact copy without a button: the service admin hears of every
  notice the group receives; a failed delivery logs, the next event
  retries }
procedure SendServiceAdminCopy(aBot: TTelegramSender; aChat: Int64);
begin
  if Conf.ServiceAdmin=0 then
    Exit;
  if not aBot.sendMessage(Conf.ServiceAdmin, Format(_sSvcNoRights, [ChatTitle(aBot, aChat)])) then
    aBot.Logger.Error(Format('Rights notice copy to #%d failed: %s',
      [Conf.ServiceAdmin, aBot.LastErrorDescription]));
end;

{ The group cannot be written to, so no notice will hang there: the service
  admin hears of it anyway, once per NoticeHours per chat - the stamp is
  stored on the attempt, a persistently failing copy must not retry per
  spammer message }
procedure SendServiceAdminFallback(aBot: TTelegramSender; aChat: Int64);
begin
  if Conf.ServiceAdmin=0 then
    Exit;
  if FallbackThrottled(aChat) then
    Exit;
  StoreFallback(aChat);
  SendServiceAdminCopy(aBot, aChat);
end;

{ Posts the notice with its Hide entry and starts the chat's window }
function PostChatNotice(aBot: TTelegramSender; aChat: Int64): Boolean;
var
  aMarkup: TReplyMarkup;
  aMessageID: Integer;
begin
  Result:=False;
  aMarkup:=TReplyMarkup.Create;
  try
    aMarkup.CreateInlineKeyBoard.Add.AddButton(_sBtnHide, RouteCmdRightsHide(aChat));
    if not aBot.sendMessage(aChat, _sGrpNoRights, pmDefault, False, aMarkup) then
    begin
      aBot.Logger.Error(Format('Rights notice to chat #%d failed: %s', [aChat, aBot.LastErrorDescription]));
      { The group gets no notice: the service admin still hears of it, on
        the fallback's own window }
      SendServiceAdminFallback(aBot, aChat);
      Exit;
    end;
  finally
    aMarkup.Free;
  end;
  aMessageID:=SentMessageID(aBot);
  EnterCriticalSection(_NoticesLock);
  try
    SetLength(_Notices, Length(_Notices)+1);
    _Notices[High(_Notices)].Chat:=aChat;
    _Notices[High(_Notices)].MessageID:=aMessageID;
    _Notices[High(_Notices)].At:=Now;
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
  Result:=True;
end;

{ The group half of a rights failure: the expired notice goes first, a
  notice still inside its window spares the group a repetition }
procedure ReportChatNotice(aBot: TTelegramSender; const aFailure: TRightsFailure);
var
  aThrottled: Boolean;
begin
  SweepStaleNotice(aBot, aFailure.Chat);
  EnterCriticalSection(_NoticesLock);
  try
    aThrottled:=FindNotice(aFailure.Chat)>=0;
  finally
    LeaveCriticalSection(_NoticesLock);
  end;
  if aThrottled then
    Exit;
  { One event of the chat sends the notice and its service copy together }
  if PostChatNotice(aBot, aFailure.Chat) then
    SendServiceAdminCopy(aBot, aFailure.Chat);
end;

procedure LogActionFailure(aBot: TTelegramSender; aAction: TBotAction; aChat, aUser: Int64;
  aMessageID: Integer; aCause: TNotifyCause);
begin
  aBot.Logger.Error(Format('%s failed: chat #%d, message #%d, user #%d, cause=%s%s',
    [_ActionNames[aAction], aChat, aMessageID, aUser, NotifyCauseName(aCause),
    IfThen(aCause=nrOther, ': '+aBot.LastErrorDescription, EmptyStr)]));
end;

function NewFailure(aChat, aUser: Int64; aMessageID: Integer; aCauses: TNotifyCauses;
  aPresser: Int64; const aCallbackID: String): TRightsFailure;
begin
  Result.Chat:=aChat;
  Result.User:=aUser;
  Result.MessageID:=aMessageID;
  Result.Causes:=aCauses;
  Result.Presser:=aPresser;
  Result.CallbackID:=aCallbackID;
end;

procedure ReportActionFailure(aBot: TTelegramSender; aORM: TBotORM; const aFailure: TRightsFailure);
var
  aRights: TNotifyCauses;
  aText: String;
begin
  aRights:=aFailure.Causes*[nrNoRestrict, nrNoDelete];
  { The presser hears of the rights and the too-old refusals; nothing in the
    classifier's remaining causes has a sentence for him }
  if (aFailure.Presser<>0) and
    (aFailure.Causes*[nrNoRestrict, nrNoDelete, nrDeleteTooOld]<>[]) and
    aORM.IsModerator(aFailure.Chat, aFailure.Presser) then
  begin
    aText:=FeedbackText(aFailure.Causes);
    if aFailure.CallbackID<>EmptyStr then
      aBot.answerCallbackQuery(aFailure.CallbackID, aText, True, EmptyStr, 5000)
    else
      if not aBot.sendMessage(aFailure.Presser, aText) then
        aBot.Logger.Error(Format('Rights feedback to #%d failed: %s',
          [aFailure.Presser, aBot.LastErrorDescription]));
  end;
  { The group notice rides only on the missing rights: a too-old delete is
    no fault of the bot's rights }
  if aRights<>[] then
    ReportChatNotice(aBot, aFailure);
end;

initialization
  InitCriticalSection(_NoticesLock);

finalization
  DoneCriticalSection(_NoticesLock);

end.
