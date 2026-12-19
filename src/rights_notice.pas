unit rights_notice;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, tgsendertypes, adminhelper_orm, telegram_failures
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

implementation

resourcestring
  _sFbNoDelete = 'The bot lacks the admin right to delete messages. Grant it in the admin rights';
  _sFbNoRestrict = 'The bot lacks the admin right to restrict members. Grant it in the admin rights';
  _sFbNoRights = 'The bot lacks the admin rights: restricting members, deleting messages. '+
    'Grant them in the admin rights';
  _sFbTooOld = 'The message is older than 48 hours, Telegram forbids deleting it';

const
  _ActionNames: array[TBotAction] of String = ('Ban', 'Delete', 'GetChat');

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
  aText: String;
begin
  { The preventive branches report through the chat notice instead; nothing
    in the classifier's remaining causes has a sentence for the presser }
  if aFailure.Presser=0 then
    Exit;
  if aFailure.Causes*[nrNoRestrict, nrNoDelete, nrDeleteTooOld]=[] then
    Exit;
  if not aORM.IsModerator(aFailure.Chat, aFailure.Presser) then
    Exit;
  aText:=FeedbackText(aFailure.Causes);
  if aFailure.CallbackID<>EmptyStr then
    aBot.answerCallbackQuery(aFailure.CallbackID, aText, True, EmptyStr, 5000)
  else
    if not aBot.sendMessage(aFailure.Presser, aText) then
      aBot.Logger.Error(Format('Rights feedback to #%d failed: %s',
        [aFailure.Presser, aBot.LastErrorDescription]));
end;

end.
