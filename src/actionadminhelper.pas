unit actionadminhelper;

{$mode objfpc}{$H+}

interface

uses
  tgtypes, tgsendertypes, brooktelegramaction, adminhelper_orm, fpjson, brk_tg_config, telegram_cmn
  ;

type

  { TAdminHelper }

  TAdminHelper = class(TWebhookAction)
  private
    FBotConfig: TBotConf;
    FBotORM: TBotORM;
    FCurrent: TCurrentEvent;
    procedure AdminSpamVerdict(const aIsSpamStr, aCallbackID: String; aInspectedChat, aExecutor: Int64;
      aInspectedMessage: Integer);
    procedure AdminReactionVerdict(const aIsSpamStr: String; aInspectedChat, aInspectedUser, aExecutor: Int64;
      const aCallbackID: String);
    procedure BtClbckGroupSettings({%H-}ASender: TObject; {%H-}ACallback: TCallbackQueryObj);
    procedure BtClbckJoinSpam({%H-}ASender: TObject; {%H-}ACallback: TCallbackQueryObj);
    procedure BtClbckRights({%H-}ASender: TObject; ACallback: TCallbackQueryObj);
    procedure BtClbckMessage({%H-}ASender: TObject; {%H-}ACallback: TCallbackQueryObj);
    procedure BtClbckSettings({%H-}ASender: TObject; {%H-}ACallback: TCallbackQueryObj);
    procedure BtClbckSettingsBack({%H-}ASender: TObject; {%H-}ACallback: TCallbackQueryObj);
    procedure BtClbckSpam({%H-}ASender: TObject; {%H-}ACallback: TCallbackQueryObj);
    procedure BtCmndSaveFilters({%H-}aSender: TObject; const {%H-}ACommand: String; {%H-}aMessage: TTelegramMessageObj);
    procedure BtCmndSettings({%H-}aSender: TObject; const {%H-}ACommand: String; aMessage: TTelegramMessageObj);
    procedure BtCmndSpam({%H-}aSender: TObject; const {%H-}ACommand: String; aMessage: TTelegramMessageObj);
    procedure BtCmndUpdate({%H-}aSender: TObject; const {%H-}ACommand: String; aMessage: TTelegramMessageObj);
    procedure BtCmndCheck({%H-}aSender: TObject; const {%H-}ACommand: String; aMessage: TTelegramMessageObj);
    procedure BtRcvChatMemberUpdated({%H-}ASender: TTelegramSender; aChatMemberUpdated: TTelegramChatMemberUpdated);
    procedure BtRcvMessage({%H-}ASender: TObject; AMessage: TTelegramMessageObj);
    { The private-chat entry of a forwarded spam report: answers a forward
      with the Spam/Not Spam card quoting it, and a plain text with the hint }
    procedure BtRcvForwarded(aMessage: TTelegramMessageObj);
    procedure BtRcvReaction({%H-}aSender: TObject; aMessageReaction: TTelegramMessageReactionUpdated);
    procedure BtClbckFSpm({%H-}ASender: TObject; ACallback: TCallbackQueryObj);
    procedure ChangeKeyboardAfterCheckedOut(aIsSpam: Boolean; aInspectedUser: Int64; const aInspectedUserName: String;
      aIsUserPrivacy: Boolean = False; const aUndoRoute: String = '');
    procedure ComfirmationErroneousBan(aInspectedChat: Int64; aInspectedMessage: Integer);
    { The Undo confirmation dialog: the text explains what the rollback
      undoes, the Yes button carries the route of the matching rollback }
    procedure AskRollbackConfirmation(const aText, aYesRoute: String);
    procedure ComfirmationRollbackReaction(aInspectedChat, aInspectedUser: Int64);
    procedure ComfirmationRollbackJoin(aInspectedChat, aInspectedUser: Int64);
    function GetBotORM: TBotORM;
    function GetCurrent: TCurrentEvent;
    { Resolves the group title and the t.me link of a moderated chat, with
      the ID-only fallback for chats the bot is no longer a member of;
      aInfo collects the identity lines for the message text: the public
      @username and the numeric chat ID }
    procedure GroupChatData(aChat: Int64; out aName, aURL, aInfo: String);
    { The inline keyboard of the per-group settings screen: the notification
      toggle, the back entry and the jump link; appends the screen text
      (the header with the group title and the identity lines) to aMsg }
    function GroupSettingsMarkup(aUser, aChat: Int64; var aMsg: String): TReplyMarkup;
    { The rating, the status and the rank hint: the part of the /settings
      screen above the group list }
    function SettingsHeadline(aUser: Int64): String;
    { The inline keyboard of /settings: one row per moderated chat with the
      jump link, the notification flag and the per-group settings entry;
      appends the section text (header, legend or the no-groups note) to aMsg }
    function NotifySettingsMarkup(aUser: Int64; var aMsg: String): TReplyMarkup;
    procedure SendComplaint;
    { Registers the command menu (setMyCommands) in English and Russian;
      True on success, the caller retries on the next request otherwise }
    function SetBotCommands: Boolean;
    procedure RollbackErroneousBan(aInspectedChat, aInspectedUser, aExecutor: Int64; aInspectedMessage: Integer;
      const aInspectedUserName: String);
    { The reaction ban is keyed by (chat,user) in the reactions table and
      touches no ratings, so its rollback is a lighter sibling of the
      message one }
    procedure RollbackErroneousReaction(aInspectedChat, aInspectedUser: Int64; const aInspectedUserName: String);
    { The join ban leaves no message row: its rollback only unbans and
      removes the spammer mark the button press had set }
    procedure RollbackErroneousJoin(aInspectedChat, aInspectedUser: Int64);
    procedure TryRollbackErroneousBan(aInspectedChat: Int64; aInspectedMessage: Integer; const aCallbackID: String;
      aCallbackMessageID: Integer);
    procedure TryRollbackErroneousReaction(aInspectedChat, aInspectedUser: Int64; const aCallbackID: String;
      aCallbackMessageID: Integer);
    procedure TryRollbackErroneousJoin(aInspectedChat, aInspectedUser: Int64; const aCallbackID: String;
      aCallbackMessageID: Integer);
    procedure UpdateModeratorsForChat(aChat, aFrom: Int64);
    { The Spam/Not Spam keyboard of the report card: the callbacks carry the
      source identity, the content key and the marker telling whether the
      card quotes the pure forwarded text }
    function ForwardReportMarkup(aChat, aMsgID, aUser: Int64; const aKey: String;
      aHasText: Boolean): TReplyMarkup;
    { Replaces the keyboard of the card the callback came from with a single
      inert entry repeating the answer given to the press }
    procedure ReplaceCardKeyboard(const aLabel: String);
    { True for a moderator of the chat and for a chat admin Telegram names:
      the stored chatmembers can lag behind /update, the admins must still
      hide the notice }
    function PresserMayHide(aChat, aUser: Int64): Boolean;
  protected
    property BotConfig: TBotConf read FBotConfig write FBotConfig;
    property Current: TCurrentEvent read GetCurrent;
    property ORM: TBotORM read GetBotORM;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Post; override;
  end;

implementation

uses
  eventlog, Classes, sysutils, StrUtils, DateUtils, adminhelper_conf, tgutils,
  spamfilter_implementer, global, rights_notice, telegram_failures
  ;

const
  { Telegram rate-limits the settings methods for hours after a burst;
    retrying a failed registration more often than this only prolongs the ban }
  _CommandsRetryDelaySec = 600;

var
  { The router creates one TAdminHelper per request and frees it afterwards,
    so an instance flag would re-register the menu on every incoming update
    (4 setMyCommands calls each) and drag the bot into daily 429 windows.
    The registration state is therefore kept process-wide }
  _CommandsSet: Boolean = False;
  _CommandsNextTry: TDateTime = 0;
  _CommandsLock: TRTLCriticalSection;

resourcestring
  _sInspctdMsgWsChckdOt='The message has already been verified';
  _sBnRlbck=            'The user''s ban was rolled back: unbanning and rating returning ';
  _sBnAlrdyRlbck=       'This ban action has already been rolled back';
  _sRctnRlbck=          'The reaction author''s ban was rolled back: the user was unbanned and unmarked as a spammer';
  _sJnRlbck=            'The new member''s ban was rolled back: the user was unbanned and unmarked as a spammer';
  _sStartText=          'Start Text for TAdminHelper';
  _sHelpText=           'Help Text for TAdminHelper';
  _sYrRtng=             'Your rating is %d';
  _sYrRghts=            'Status: %s';
  _sCnfrmtnRlbckBn=     'Do you think the ban was wrong? '+
    'If the ban is rolled back, the complainant''s rating will be downgraded and '+
    'the inspected user who sent this message will be unbanned.';
  _sCnfrmtnRlbckRctn=   'Do you think the ban was wrong? '+
    'If the ban is rolled back, the author of the reaction will be unbanned '+
    'and no longer treated as a spammer.';
  _sCnfrmtnRlbckJn=     'Do you think the ban was wrong? '+
    'If the ban is rolled back, the new member will be unbanned '+
    'and no longer treated as a spammer.';
  _sCmplnntIsFldByBt=   'The complaint is filed by the bot itself';
  _sDbgSpmInf=          'Ln spam probability: %n, Ln ham probability: %n. Spam Factor: %n'; 
  _sSpmBsEmj=           'It is identified as a spam based on emojies in the message';
  _sUndeliverableAdmins= 'These admins do not receive moderation notifications because they never opened the chat with the bot (or blocked it):' + LineEnding + '%s' + LineEnding +
    'After they open the chat, run /update to retry.';
  _sYrGrps=             'Groups you receive moderation notifications for:';
  _sNtfLgnd=            '🔔 — on, 🔕 — off; tap the flag to toggle. '+
    'The bot also turns the notifications off itself when it cannot deliver a message to you';
  _sNoGrps=             'You are not receiving moderation notifications in any group yet';
  _sGrpSttngs=          '⚙️ Group settings: %s';
  _sGrpId=              'ID: %d';
  _sNtfBtnOn=           'Notifications: on';
  _sNtfBtnOff=          'Notifications: off';
  _sJnBtnOn=            'New members: on';
  _sJnBtnOff=           'New members: off';
  _sBtnBack=            '◀️ Back';
  _sFrwrdHnt=           'Forward a spam message here: the bot will offer to mark it as spam or not spam. '+
    'Messages whose sender hides the forwarding details cannot be processed';
  _sFrwrdMdia=          'A forwarded media message without text';
  _sFrwrdFlD=           'The complaint was filed: the moderators of the source chat will decide';
  _sFrwrdMrkd=          'The author was marked as a spammer: the bot will ban him on every join';
  _sFrwrdTrnd=          'The filter was trained on this message';
  _sFrwrdNoAth=         'The author of this message is unknown: there is nothing to mark';
  _sFrwrdNoChat=        'The bot is no longer a member of the chat this message came from';
  _sFrwrdStale=         'This card is outdated: forward the message to the bot again';
  _sFrwrdNoVrdct=       'Only a moderator or a Guard can pass or overturn a verdict';
  _sFrwrdClmSpm=        'The report is accepted: the rating grows when a moderator or a Guard confirms it is spam';
  _sFrwrdClmHam=        'The report is accepted: the rating grows when a moderator or a Guard confirms it is not spam';
  _sFrwrdClmDne=        'The report is accepted and waits for a verdict';
  _sFrwrdClmCnfmd=      'This message already has a verdict: your report is confirmed';
  _sFrwrdClmRftd=       'This message already has a verdict: your report is refuted';
  _sFrwrdVrdctDne=      'This message already has this verdict';
  _sFrwrdVrdctFnl=      'This message has already been reviewed once: its verdict is final';
  _sCnfrmtnRlbckFrwrd=  'Do you think the mark was wrong? '+
    'If the mark is rolled back, the author will no longer be treated as a spammer.';
  _sFrwrdUnmrkd=        'The author is no longer treated as a spammer';

  { The /check diagnostics: the table a chat admin gets about the bot's own
    rights in every moderated chat }
  _sChkHead=       'The bot''s rights in the moderated chats:';
  _sChkNone=       'all the needed rights are in place';
  _sChkMiss=       'missing: %s';
  _sChkNoDelete=   'message deletion';
  _sChkNoRestrict= 'member restriction';
  _sChkNoChats=    'The bot moderates no chats yet';

const
  { setMyCommands descriptions: plain literals because the resourcestring
    machinery translates lazily per-user on incoming updates, while the
    command menu is registered once per language on the Telegram side }
  _CmdSpamDscrEn=    'Report spam: send as a reply to the spam message';
  _CmdSpamDscrRu=    'Пожаловаться на спам: отправьте в ответ на сообщение спамера';
  _CmdUpdTxDscrEn=   'Refresh the chat administrators list (for admins)';
  _CmdUpdTxDscrRu=   'Обновить список администраторов чата (для админов)';
  _CmdSttngsDscrEn=  'Show your rating, status and notification settings';
  _CmdSttngsDscrRu=  'Показать ваш рейтинг, статус и настройки уведомлений';
  _CmdHlpDscrEn=     'How the bot works';
  _CmdHlpDscrRu=     'Как устроен бот';

  _emjNtfOn = '🔔';
  _emjNtfOff= '🔕';
  _emjGrpSttngs='⚙️';
  _emjNwMmbr= '🆕';

{ TAdminHelper }

procedure TAdminHelper.BtClbckSpam(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aInspectedChat, aCurrentUserID, aPar3: Int64;
  aPar: String;
  aIsReaction: Boolean;

  function NPar(N: Byte): String;
  begin
    Result:=ExtractDelimited(N, ACallback.Data, [' ']);
  end;

  procedure AdminVerdict;
  begin
    if aIsReaction then
      AdminReactionVerdict(aPar, aInspectedChat, aPar3, aCurrentUserID, ACallback.ID)
    else begin
      Current.InspectedMessage:=ACallback.Message.Text;
      AdminSpamVerdict(aPar, ACallback.ID, aInspectedChat, aCurrentUserID,  aPar3);
    end;
  end;

begin
  aPar:=NPar(2);
  if aPar='hide' then
  begin
    Bot.deleteMessage(ACallback.Message.MessageId);
    Exit;
  end;
  if not TryStrToInt64(aPar, aInspectedChat) then
    Exit;
  aIsReaction:=(NPar(5)='r');
  if not TryStrToInt64(NPar(3), aPar3) then
    Exit;
  aCurrentUserID:=ACallback.From.ID;
  if not ORM.IsModerator(aInspectedChat, aCurrentUserID) then
    Exit;
  aPar:=NPar(4);
  case aPar of
    _dtRC: if aIsReaction then
             ComfirmationRollbackReaction(aInspectedChat, aPar3)
           else
             ComfirmationErroneousBan(aInspectedChat, aPar3);
    _dtR:  if aIsReaction then
             TryRollbackErroneousReaction(aInspectedChat, aPar3, ACallback.ID, ACallback.Message.MessageId)
           else
             TryRollbackErroneousBan(aInspectedChat, aPar3, ACallback.ID, ACallback.Message.MessageId);
  else
    AdminVerdict;
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtCmndSaveFilters(aSender: TObject; const ACommand: String; aMessage: TTelegramMessageObj);
begin
  if Bot.CurrentChatId=Conf.ServiceAdmin then
    _SpamFilterWorker.Save;
end;

procedure TAdminHelper.BtCmndSettings(aSender: TObject; const ACommand: String; aMessage: TTelegramMessageObj);
var
  aMsg: String;
  aMarkup: TReplyMarkup;
begin
  { Keep groups silent as /spam and /update do: remove the command,
    the answer always goes to the private chat with the member }
  if aMessage.Chat.ChatType<>ctPrivate then
    Bot.deleteMessage(aMessage.ChatId, aMessage.MessageId)
  else
    { The member demonstrably receives our messages: stale "undeliverable"
      marks from earlier failed notifications are cleared }
    ORM.ResetNotifyErrors(aMessage.From.ID);
  aMsg:=SettingsHeadline(aMessage.From.ID);
  aMarkup:=NotifySettingsMarkup(aMessage.From.ID, aMsg);
  try
    Bot.sendMessage(aMessage.From.ID, aMsg, pmDefault, False, aMarkup);
  finally
    aMarkup.Free;
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtClbckSettings(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aChat: Int64;
  aMarkup: TReplyMarkup;
  aDummy: String;
  aOn: Boolean;
begin
  { RouteCmdNotify: 'set <chat> <1|0>' }
  if not TryStrToInt64(ExtractDelimited(2, ACallback.Data, [' ']), aChat) then
    Exit;
  if not ORM.IsModerator(aChat, ACallback.From.ID) then
    Exit;
  aOn:=ExtractDelimited(3, ACallback.Data, [' '])='1';
  ORM.SetUserNotify(aChat, ACallback.From.ID, aOn);
  { The flags live in the keyboard only: the text stays, redraw the markup }
  if Assigned(ACallback.Message) then
  begin
    aDummy:=EmptyStr;
    aMarkup:=NotifySettingsMarkup(ACallback.From.ID, aDummy);
    try
      Bot.editMessageReplyMarkup(ACallback.Message.ChatId, ACallback.Message.MessageId, EmptyStr, aMarkup);
    finally
      aMarkup.Free;
    end;
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtClbckGroupSettings(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aChat: Int64;
  aFlag: String;
  aMarkup: TReplyMarkup;
  aMsg: String;
begin
  { gset <chat> opens the per-group screen; gset <chat> <1|0> toggles the
    notification flag; gset <chat> <1|0> jn toggles the new-members flag;
    either toggle keeps the user on that screen }
  if not TryStrToInt64(ExtractDelimited(2, ACallback.Data, [' ']), aChat) then
    Exit;
  if not ORM.IsModerator(aChat, ACallback.From.ID) then
    Exit;
  aFlag:=ExtractDelimited(3, ACallback.Data, [' ']);
  if (aFlag='0') or (aFlag='1') then
    if ExtractDelimited(4, ACallback.Data, [' '])=_dtJn then
      ORM.SetUserJoinNotify(aChat, ACallback.From.ID, aFlag='1')
    else
      ORM.SetUserNotify(aChat, ACallback.From.ID, aFlag='1');
  if Assigned(ACallback.Message) then
  begin
    aMsg:=EmptyStr;
    aMarkup:=GroupSettingsMarkup(ACallback.From.ID, aChat, aMsg);
    try
      Bot.editMessageText(aMsg, ACallback.Message.ChatId, ACallback.Message.MessageId,
        pmDefault, False, EmptyStr, aMarkup);
    finally
      aMarkup.Free;
    end;
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtClbckSettingsBack(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aMarkup: TReplyMarkup;
  aMsg: String;
begin
  if not Assigned(ACallback.Message) then
    Exit;
  aMsg:=SettingsHeadline(ACallback.From.ID);
  aMarkup:=NotifySettingsMarkup(ACallback.From.ID, aMsg);
  try
    Bot.editMessageText(aMsg, ACallback.Message.ChatId, ACallback.Message.MessageId,
      pmDefault, False, EmptyStr, aMarkup);
  finally
    aMarkup.Free;
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtClbckJoinSpam(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aChat, aUserID: Int64;
  aName: String;
begin
  { jspam <chat> <user> bans the just-joined member; jspam <chat> <user> rc
    asks the rollback confirmation first; jspam <chat> <user> r performs the
    rollback: unbanning and removing the spammer mark the press had set }
  if not TryStrToInt64(ExtractDelimited(2, ACallback.Data, [' ']), aChat) then
    Exit;
  if not TryStrToInt64(ExtractDelimited(3, ACallback.Data, [' ']), aUserID) then
    Exit;
  if not ORM.IsModerator(aChat, ACallback.From.ID) then
    Exit;
  case ExtractDelimited(4, ACallback.Data, [' ']) of
    _dtRC: ComfirmationRollbackJoin(aChat, aUserID);
    _dtR:  TryRollbackErroneousJoin(aChat, aUserID, ACallback.ID, ACallback.Message.MessageId);
  else
    begin
      aName:=ORM.UserByID(aUserID).Name;
      if aName.IsEmpty then
        aName:='#'+aUserID.ToString;
      { The context line precedes the ban: the library's failure records
        carry no chat, so this one ties them to the join ban and its
        executor }
      Bot.Logger.Info(Format('Join spam verdict: chat #%d, member #%d by moderator #%d',
        [aChat, aUserID, ACallback.From.ID]));
      if not Bot.banChatMember(aChat, aUserID) then
      begin
        LogActionFailure(Bot, baBan, aChat, aUserID, 0,
          ClassifyActionFailure(baBan, Bot.LastErrorDescription));
        { The presser hears of the failed ban right on his tap }
        ReportActionFailure(Bot, ORM, NewFailure(aChat, aUserID, 0,
          [ClassifyActionFailure(baBan, Bot.LastErrorDescription)], ACallback.From.ID, ACallback.ID));
      end;
      { The global spammer status turns every further join into an instant ban }
      ORM.SaveUserSpamStatus(aUserID, aName);
      { The verdict replaces the keyboard, so the other moderators see it done;
        the undo entry lets any moderator - including the one who just banned -
        roll the action back without touching the database }
      ChangeKeyboardAfterCheckedOut(True, aUserID, aName, False,
        RouteCmdJoinRollback(aChat, aUserID, True));
    end;
  end;
  Bot.UpdateProcessed:=True;
end;

{ The rights notice of the group: rights hide <chat> deletes the notice -
  moderators of the chat and the chat admins answer, the rest read the
  alert. A hidden notice reopens the window: the next failure posts a fresh
  one }
procedure TAdminHelper.BtClbckRights(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aChat: Int64;
begin
  if not TryStrToInt64(ExtractDelimited(3, ACallback.Data, [' ']), aChat) then
    Exit;
  if PresserMayHide(aChat, ACallback.From.ID) then
  begin
    if Assigned(ACallback.Message) then
      if not Bot.deleteMessage(ACallback.Message.ChatId, ACallback.Message.MessageId) then
        LogActionFailure(Bot, baDelete, aChat, ACallback.From.ID, ACallback.Message.MessageId,
          ClassifyActionFailure(baDelete, Bot.LastErrorDescription));
    ForgetNotice(aChat);
    Bot.answerCallbackQuery(ACallback.ID, EmptyStr, False, EmptyStr, 0);
  end
  else
    Bot.answerCallbackQuery(ACallback.ID, _sFbModsOnly, True, EmptyStr, 5000);
  Bot.UpdateProcessed:=True;
end;

function TAdminHelper.PresserMayHide(aChat, aUser: Int64): Boolean;
var
  aMember: TTelegramChatMember;
begin
  Result:=ORM.IsModerator(aChat, aUser);
  if Result then
    Exit;
  if Bot.getChatMember(aChat, aUser, aMember) then
    try
      Result:=aMember.StatusType in [msCreator, msAdministrator];
    finally
      aMember.Free;
    end;
end;

function TAdminHelper.NotifySettingsMarkup(aUser: Int64; var aMsg: String): TReplyMarkup;
var
  aChats: TopfChatMembers.TEntities;
  aChatMember: TChatMember;
  aKB: TInlineKeyboard;
  aRow: TInlineKeyboardButtons;
  aName, aURL, aInfo: String;
  aHasChats: Boolean;

begin
  Result:=TReplyMarkup.Create;
  aChats:=TopfChatMembers.TEntities.Create;
  try
    ORM.GetModeratedChats(aUser, aChats);
    aHasChats:=False;
    for aChatMember in aChats do
      if aChatMember.Moderator then
      begin
        if not aHasChats then
        begin
          aHasChats:=True;
          aMsg+=LineEnding+_sYrGrps+LineEnding+_sNtfLgnd;
          aKB:=Result.CreateInlineKeyBoard;
        end;
        GroupChatData(aChatMember.Chat, aName, aURL, aInfo);
        aRow:=aKB.Add;
        aRow.AddButtonUrl(aName, aURL);
        { The flag shows the effective state; the callback carries the new
          NotifyOn value: off for a shown bell, on for a crossed one }
        if aChatMember.NotifyOn and aChatMember.NotifyOk then
          aRow.AddButton(_emjNtfOn, RouteCmdNotify(aChatMember.Chat, False))
        else
          aRow.AddButton(_emjNtfOff, RouteCmdNotify(aChatMember.Chat, True));
        { The per-group screen starts as the same toggle with a back entry;
          more settings for the single group land here }
        aRow.AddButton(_emjGrpSttngs, RouteCmdGroupSettings(aChatMember.Chat));
      end;
    if not aHasChats then
      aMsg+=LineEnding+_sNoGrps;
  finally
    aChats.Free;
  end;
end;

{ Falls back to what the chat ID alone can tell when the bot is no longer
  in the chat and getChat fails: t.me/c/ links open for members anyway.
  aInfo names the group beyond the title for the message text: the public
  @username everyone can open and the numeric ID that survives renamings;
  empty in the fallback where the shown name already is the ID }
procedure TAdminHelper.GroupChatData(aChat: Int64; out aName, aURL, aInfo: String);
var
  aChatObj: TTelegramChatObj;
begin
  aName:=EmptyStr;
  aInfo:=EmptyStr;
  aChatObj:=nil;
  if Bot.getChat(aChat, aChatObj) then
    try
      aName:=aChatObj.Title;
      if aName.IsEmpty then
        aName:='@'+aChatObj.Username;
      aURL:=BuildMsgUrl(aChatObj);
      { The @username line is skipped when the name already is that handle }
      if (not aChatObj.Username.IsEmpty) and (aName<>'@'+aChatObj.Username) then
        aInfo+=LineEnding+'@'+aChatObj.Username;
      aInfo+=LineEnding+Format(_sGrpId, [aChat]);
    finally
      aChatObj.Free;
    end
  else begin
    aName:=aChat.ToString;
    if StartsStr('-100', aName) then
      aURL:='https://t.me/c/'+RightStr(aName, Length(aName)-4)
    else
      aURL:='https://t.me/';
    aName:='#'+aName;
  end;
  if aName.IsEmpty then
    aName:='#'+aChat.ToString;
end;

function TAdminHelper.GroupSettingsMarkup(aUser, aChat: Int64; var aMsg: String): TReplyMarkup;
var
  aChats: TopfChatMembers.TEntities;
  aChatMember: TChatMember;
  aKB: TInlineKeyboard;
  aRow: TInlineKeyboardButtons;
  aName, aURL, aInfo: String;
  aJoinNotifyOn: Boolean;
  aNotifyOn: Boolean;
begin
  Result:=TReplyMarkup.Create;
  GroupChatData(aChat, aName, aURL, aInfo);
  { The screen carries the group identity in the text itself: the title in
    the header, then the @username and the numeric ID on their own lines }
  aMsg+=Format(_sGrpSttngs, [aName]);
  aMsg+=aInfo;
  { The toggles show the effective state like the list flags do }
  aJoinNotifyOn:=False;
  aNotifyOn:=False;
  aChats:=TopfChatMembers.TEntities.Create;
  try
    ORM.GetModeratedChats(aUser, aChats);
    for aChatMember in aChats do
      if aChatMember.Chat=aChat then
      begin
        aJoinNotifyOn:=aChatMember.JoinNotify;
        aNotifyOn:=aChatMember.NotifyOn and aChatMember.NotifyOk;
        Break;
      end;
  finally
    aChats.Free;
  end;
  aKB:=Result.CreateInlineKeyBoard;
  aRow:=aKB.Add;
  if aNotifyOn then
    aRow.AddButton(_emjNtfOn+' '+_sNtfBtnOn, RouteCmdGroupSettings(aChat, False))
  else
    aRow.AddButton(_emjNtfOff+' '+_sNtfBtnOff, RouteCmdGroupSettings(aChat, True));
  { The new-members opt-in is shown raw: unlike the notifications flag it has
    no deliverability state of its own }
  aRow:=aKB.Add;
  if aJoinNotifyOn then
    aRow.AddButton(_emjNwMmbr+' '+_sJnBtnOn, RouteCmdGroupSettingsJoin(aChat, False))
  else
    aRow.AddButton(_emjNwMmbr+' '+_sJnBtnOff, RouteCmdGroupSettingsJoin(aChat, True));
  aRow:=aKB.Add;
  aRow.AddButton(_sBtnBack, RouteCmdSettingsBack);
  aRow.AddButtonUrl(aName, aURL);
end;

function TAdminHelper.SettingsHeadline(aUser: Int64): String;
var
  aHint: String;
  aRate: Integer;
begin
  aRate:=ORM.UserByID(aUser).Rate;
  Result:=Format(_sYrRtng, [aRate])+LineEnding+
    Format(_sYrRghts, [DefenderStatusText(DefenderStatusOf(aRate, Conf.PatrolRate, Conf.GuardRate))]);
  aHint:=NextRankHint(aRate, Conf.PatrolRate, Conf.GuardRate);
  if not aHint.IsEmpty then
    Result+=LineEnding+aHint;
end;

procedure TAdminHelper.BtCmndSpam(aSender: TObject; const ACommand: String; aMessage: TTelegramMessageObj);
var
  aInspectedMessage: TTelegramMessageObj;
begin
  aInspectedMessage:=aMessage.ReplyToMessage;
  if Assigned(aInspectedMessage) then
  begin
    Current.AssignInspectedFromMsg(aInspectedMessage);
    Current.Complainant:=aMessage.From;
    Bot.deleteMessage(aMessage.MessageId);
    Bot.Logger.Info(Format('Spam report: chat #%d, reported message #%d by #%d, complainant #%d',
      [Current.InspectedChat.ID, aInspectedMessage.MessageId, Current.InspectedUser.ID, aMessage.From.ID]));
    SendComplaint;
  end
  else begin
    { The command reached us but Telegram omitted reply_to_message: the target
      is either deleted already or not visible to the bot. Log enough to
      diagnose - without it the command just disappears silently }
    Bot.Logger.Info(Format('Spam report dropped: chat #%d, command #%d by #%d has no reply_to_message',
      [aMessage.ChatId, aMessage.MessageId, aMessage.From.ID]));
    Bot.deleteMessage(aMessage.MessageId);
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtCmndUpdate(aSender: TObject; const ACommand: String; aMessage: TTelegramMessageObj);
var
  aChatID, aUserID: Int64;
  aMsgID: Integer;
begin
  aChatID:=aMessage.ChatId;
  aMsgID:=aMessage.MessageId;
  aUserID:=aMessage.From.ID;
  Bot.deleteMessage(aChatID, aMsgID);
  UpdateModeratorsForChat(aChatID, aUserID);
  Bot.UpdateProcessed:=True;
end;

{ The manual rights diagnostic: a chat admin's /check asks Telegram for the
  bot's own membership in every moderated chat and reports the status and
  the missing permissions of each; the notice machinery never reads this -
  the failures themselves stay its source. The typed member carries no
  rights, so the answer's raw JSON is read directly }
procedure TAdminHelper.BtCmndCheck(aSender: TObject; const ACommand: String; aMessage: TTelegramMessageObj);
var
  aBotID, aChat: Int64;
  aChats: TInt64List;
  aChatObj: TTelegramChatObj;
  aMember: TTelegramChatMember;
  aName: String;
  aReport: TStringList;
  I: Integer;

  function StatusText(aStatus: TChatMemberStatus): String;
  begin
    case aStatus of
      msCreator:      Result:='the creator';
      msAdministrator: Result:='an administrator';
      msMember:       Result:='a plain member';
      msRestricted:   Result:='restricted';
      msLeft:         Result:='out of the chat (left)';
      msKicked:       Result:='out of the chat (kicked)';
    else
      Result:='of unknown status';
    end;
  end;

  { The rights ride in the raw answer only: the typed wrapper names no
    permissions; the creator holds everything by definition }
  function MissingRights(const aMemberJSON: String): String;
  var
    aData: TJSONData;
    aHasDelete, aHasRestrict: Boolean;
  begin
    Result:=EmptyStr;
    aData:=GetJSON(aMemberJSON);
    try
      aHasDelete:=TJSONObject(aData).Get('can_delete_messages', False);
      aHasRestrict:=TJSONObject(aData).Get('can_restrict_members', False);
    finally
      aData.Free;
    end;
    if not aHasDelete then
      Result:=_sChkNoDelete;
    if not aHasRestrict then
      if Result.IsEmpty then
        Result:=_sChkNoRestrict
      else
        Result+=', '+_sChkNoRestrict;
    if Result.IsEmpty then
      Result:=_sChkNone
    else
      Result:=Format(_sChkMiss, [Result]);
  end;

begin
  { Only a chat admin asking in the chat he administers }
  if aMessage.Chat.ChatType=ctPrivate then
    Exit;
  if not Bot.getChatMember(aMessage.ChatId, aMessage.From.ID, aMember) then
    Exit;
  try
    if not (aMember.StatusType in [msCreator, msAdministrator]) then
      Exit;
  finally
    aMember.Free;
  end;
  Bot.deleteMessage(aMessage.ChatId, aMessage.MessageId);
  { The bot's own identity the membership calls ask about }
  if not Bot.getMe then
    Exit;
  aBotID:=Bot.BotUser.ID;
  aChats:=TInt64List.Create;
  aReport:=TStringList.Create;
  try
    ORM.GetModeratedChatList(aChats);
    if aChats.Count=0 then
      Bot.sendMessage(aMessage.From.ID, _sChkNoChats)
    else begin
      for I:=0 to aChats.Count-1 do
      begin
        aChat:=aChats[I];
        aName:=EmptyStr;
        aChatObj:=nil;
        if Bot.getChat(aChat, aChatObj) then
          try
            aName:=aChatObj.Title;
            if aName.IsEmpty then
              aName:='@'+aChatObj.Username;
          finally
            aChatObj.Free;
          end;
        if aName.IsEmpty then
          aName:='#'+aChat.ToString;
        if not Bot.getChatMember(aChat, aBotID, aMember) then
          aReport.Add(Format('%s: getChatMember failed (%s)', [aName, Bot.LastErrorDescription]))
        else
          try
            if aMember.StatusType=msAdministrator then
              aReport.Add(Format('%s: %s, %s',
                [aName, StatusText(aMember.StatusType), MissingRights(aMember.AsString)]))
            else
              aReport.Add(Format('%s: %s, %s',
                [aName, StatusText(aMember.StatusType), _sChkNone]));
          finally
            aMember.Free;
          end;
      end;
      Bot.sendMessage(aMessage.From.ID, _sChkHead+LineEnding+aReport.Text);
    end;
  finally
    aReport.Free;
    aChats.Free;
  end;
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.BtRcvChatMemberUpdated(ASender: TTelegramSender; aChatMemberUpdated: TTelegramChatMemberUpdated);
var
  aCause: TNotifyCause;
  aIsNew: Boolean;
  aUserID: Int64;
begin
  if aChatMemberUpdated.NewChatMember.StatusType<>msMember then
    Exit;
  Current.InspectedUser:=aChatMemberUpdated.NewChatMember.User;
  aUserID:=Current.InspectedUser.ID;
  aIsNew:=not ORM.GetUserByID(aUserID);
  if ORM.User.Spammer=_msSpam then
  begin
    Current.InspectedChat:=aChatMemberUpdated.Chat;
    { The context line precedes the ban: the library's failure records carry
      no chat, so this one ties them to the joined member }
    Bot.Logger.Info(Format('Preventive ban: chat #%d, user #%d', [Current.InspectedChat.ID, aUserID]));
    if not Bot.banChatMember(Current.InspectedChat.ID, aUserID) then
    begin
      aCause:=ClassifyActionFailure(baBan, Bot.LastErrorDescription);
      LogActionFailure(Bot, baBan, Current.InspectedChat.ID, aUserID, 0, aCause);
      { The group hears of the failed rights; nobody pressed, so no presser
        feedback rides along }
      ReportActionFailure(Bot, ORM, NewFailure(Current.InspectedChat.ID, aUserID, 0,
        [aCause], 0, EmptyStr));
    end;
    Current.Complainant:=nil;
    Current.InspectedMessageID:=0;
    Current.SendMessagesToAdmins(True, True);
    Exit;
  end;
  ORM.User.Name:=CaptionFromUser(Current.InspectedUser);
  ORM.SaveUserAppearance(aIsNew);
  ORM.SaveMembershipAppearance(aChatMemberUpdated.Chat.ID, aUserID);
  { The global spammers were already reported by the preventive-ban branch
    above; a clean member is announced only to the moderators who opted in }
  Current.InspectedChat:=aChatMemberUpdated.Chat;
  Current.NotifyNewMember;
end;

procedure TAdminHelper.BtRcvMessage(ASender: TObject; AMessage: TTelegramMessageObj);
var
  aCause: TNotifyCause;
  aCauses: TNotifyCauses;
begin
  Current.AssignInspectedFromMsg(AMessage);
  Current.Complainant:=nil;
  if AMessage.Chat.ChatType=ctPrivate then
  begin
    { The private chat moderates nothing: a forwarded message becomes a spam
      report, everything else is answered with the hint }
    BtRcvForwarded(AMessage);
    Bot.UpdateProcessed:=True;
    Exit;
  end;
  if not Current.IsGroup then
    Exit;
  { The lazy auto-delete of an unhidden rights notice: the chat's own
    messages are its timer }
  SweepStaleNotice(Bot, Current.InspectedChat.ID);
  { Check if there is a service message (without text or media) }
  if Current.ContentType=cntUnknown then
    Exit;
  if not Assigned(Current.InspectedUser) then
    Exit;
  if ORM.UserByID(AMessage.From.ID).Spammer=_msSpam then
  begin
    Current.AddMessage;
    Current.SendMessagesToAdmins(True, False);
    { The context lines precede the calls: the library's failure records
      carry no chat, so these tie them to the spammer's message }
    Bot.Logger.Info(Format('Preventive ban: chat #%d, message #%d, user #%d',
      [Current.InspectedChat.ID, Current.InspectedMessageID, Current.InspectedUser.ID]));
    aCauses:=[];
    if not Bot.deleteMessage(Current.InspectedChat.ID, Current.InspectedMessageID) then
    begin
      aCause:=ClassifyActionFailure(baDelete, Bot.LastErrorDescription, AMessage.Date);
      Include(aCauses, aCause);
      LogActionFailure(Bot, baDelete, Current.InspectedChat.ID, Current.InspectedUser.ID,
        Current.InspectedMessageID, aCause);
    end;
    if not Bot.banChatMember(Current.InspectedChat.ID, Current.InspectedUser.ID) then
    begin
      aCause:=ClassifyActionFailure(baBan, Bot.LastErrorDescription);
      Include(aCauses, aCause);
      LogActionFailure(Bot, baBan, Current.InspectedChat.ID, Current.InspectedUser.ID,
        Current.InspectedMessageID, aCause);
    end;
    { The group hears of the failed rights; nobody pressed, so no presser
      feedback rides along }
    if aCauses<>[] then
      ReportActionFailure(Bot, ORM, NewFailure(Current.InspectedChat.ID, Current.InspectedUser.ID,
        Current.InspectedMessageID, aCauses, 0, EmptyStr));
    Exit;
  end;
  if not Conf.SpamFilter.Enabled then
    Exit;
  if ORM.IsNewbieInChat(Current.InspectedChat.ID, AMessage.From.ID) then
    if not Current.InspectedMessage.IsEmpty then
      _SpamFilterWorker.Classify(Current)
    else
      Current.ProcessComplaint(False, _msUnknown);
end;

procedure TAdminHelper.BtRcvReaction(aSender: TObject; aMessageReaction: TTelegramMessageReactionUpdated);
var
  aCause: TNotifyCause;
  aChatMember: TTelegramChatMember;
begin
  Current.AssignInspectedFromRctn(aMessageReaction);
  Current.Complainant:=nil;
  if not Current.IsGroup then
    Exit;
  if not Assigned(Current.InspectedUser) then
    Exit;
  if ORM.UserByID(Current.InspectedUser.ID).Spammer=_msSpam then
  begin
    Current.AddMessage(True);
    Current.SendMessagesToAdmins(True, False, True);
    { The context line precedes the ban: the library's failure records carry
      no chat, so this one ties them to the reaction author }
    Bot.Logger.Info(Format('Preventive ban: chat #%d, message #%d, user #%d',
      [Current.InspectedChat.ID, Current.InspectedMessageID, Current.InspectedUser.ID]));
    if not Bot.banChatMember(Current.InspectedChat.ID, Current.InspectedUser.ID) then
    begin
      aCause:=ClassifyActionFailure(baBan, Bot.LastErrorDescription);
      LogActionFailure(Bot, baBan, Current.InspectedChat.ID, Current.InspectedUser.ID,
        Current.InspectedMessageID, aCause);
      { The group hears of the failed rights; nobody pressed, so no presser
        feedback rides along }
      ReportActionFailure(Bot, ORM, NewFailure(Current.InspectedChat.ID, Current.InspectedUser.ID,
        Current.InspectedMessageID, [aCause], 0, EmptyStr));
    end;
    Exit;
  end;
  if not Conf.SpamFilter.Enabled then
    Exit;
  if ORM.IsNewbieInChat(Current.InspectedChat.ID, Current.InspectedUser.ID) and
    Bot.getChatMember(Current.InspectedChat.ID, Current.InspectedUser.ID, aChatMember) then
    try
      if aChatMember.StatusType<>msMember then
        Current.ProcessSpamReaction(False, _msUnknown);
    finally
      aChatMember.Free;
    end;
end;

{ The private chat moderates nothing: a forward the origin lets the bot
  attribute turns into the verdict card replying to it, a plain text into
  the hint, everything else stays silent }
procedure TAdminHelper.BtRcvForwarded(aMessage: TTelegramMessageObj);
var
  aChatID, aUserID: Int64;
  aHasText: Boolean;
  aKey, aText: String;
  aMarkup: TReplyMarkup;
  aMsgID: Integer;
begin
  if not ForwardReportIdentity(aMessage, aChatID, aUserID, aMsgID, aKey, aHasText) then
  begin
    if not aMessage.Text.IsEmpty then
      Bot.sendMessage(_sFrwrdHnt);
    Exit;
  end;
  { Service forwards carry nothing to report }
  if Current.ContentType=cntUnknown then
    Exit;
  { A user origin is keyed by its content: without text and media there is
    nothing to store a claim or a verdict under }
  if ((aChatID=0) or (aMsgID=0)) and aKey.IsEmpty then
    Exit;
  { The forwarder demonstrably reads the bot: the stale undeliverable marks
    clear exactly like on /settings }
  ORM.ResetNotifyErrors(aMessage.From.ID);
  Bot.Logger.Info(Format('Forwarded report: chat #%d, message #%d, author #%d, reporter #%d',
    [aChatID, aMsgID, aUserID, aMessage.From.ID]));
  if Current.InspectedMessage.IsEmpty then
    aText:=_sFrwrdMdia
  else
    aText:=ClipForwardText(Current.InspectedMessage);
  aMarkup:=ForwardReportMarkup(aChatID, aMsgID, aUserID, aKey, aHasText);
  try
    { The card replies to the forward and carries the forwarded text itself:
      the verdict handler trains the filter on exactly this text }
    Bot.sendMessage(aMessage.From.ID, aText, pmDefault, False, aMarkup, aMessage.MessageId);
  finally
    aMarkup.Free;
  end;
end;

function TAdminHelper.ForwardReportMarkup(aChat, aMsgID, aUser: Int64; const aKey: String;
  aHasText: Boolean): TReplyMarkup;
var
  aBtn: TInlineKeyboardButton;
  aLine: TInlineKeyboardButtons;
begin
  Result:=TReplyMarkup.Create;
  aLine:=Result.CreateInlineKeyBoard.Add;
  aBtn:=TInlineKeyboardButton.Create('Spam');
  aBtn.Style:='danger';
  aBtn.callback_data:=RouteCmdForwardSpam(aChat, aMsgID, aUser, True, aKey, aHasText);
  aLine.Add(aBtn);
  aBtn:=TInlineKeyboardButton.Create('Not Spam');
  aBtn.Style:='success';
  aBtn.callback_data:=RouteCmdForwardSpam(aChat, aMsgID, aUser, False, aKey, aHasText);
  aLine.Add(aBtn);
end;

procedure TAdminHelper.ReplaceCardKeyboard(const aLabel: String);
var
  aReplyMarkup: TReplyMarkup;
begin
  if not Assigned(Bot.CurrentMessage) then
    Exit;
  aReplyMarkup:=TReplyMarkup.Create;
  try
    aReplyMarkup.CreateInlineKeyBoard.Add.AddButton(aLabel, RouteMsgForwardClaim);
    Bot.editMessageReplyMarkup(Bot.CurrentMessage.ChatId, Bot.CurrentMessage.MessageId, EmptyStr,
      aReplyMarkup);
  finally
    aReplyMarkup.Free;
  end;
end;

{ A press on the Spam/Not Spam card of a forwarded report works like /spam,
  which everyone may send while the rank decides what it does: the users
  carrying the verdict right - Guards everywhere, moderators inside the
  chat the content ties to - pass a verdict that trains the filter and is
  stored under the content key, everyone else files a claim that trains
  nothing and waits for a verdict on the same content to confirm or refute
  it. The Undo entry overturns a spam verdict the way the moderators roll a
  ban back }
procedure TAdminHelper.BtClbckFSpm(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aAuthor: TTelegramUserObj;
  aCanBeSilent, aCanVerdict, aHasText, aIsNewbie, aIsSpam: Boolean;
  aCauses: TNotifyCauses;
  aChatObj: TTelegramChatObj;
  aChatID, aUserID: Int64;
  aDefenderStatus: TDefenderStatus;
  aMsgID, aRate, aSpamStatus: Integer;
  aKey, aKeyToken, aLabel, aMarker, aName: String;

  function NPar(N: Byte): String;
  begin
    Result:=ExtractDelimited(N, ACallback.Data, [' ']);
  end;

  procedure Toast(const aText: String);
  begin
    Bot.answerCallbackQuery(ACallback.ID, aText, False, EmptyStr, 5000);
  end;

  { The author object the complaint machinery captions the cards with: only
    the stored name survives the forward, and it is exactly what the group
    verdict cards show for the inspected user }
  function CreateInspectedAuthor: TTelegramUserObj;
  var
    aUserJSON: TJSONObject;
  begin
    aUserJSON:=TJSONObject.Create;
    try
      aUserJSON.Add('id', aUserID);
      aUserJSON.Add('first_name', aName);
      Result:=TTelegramUserObj.Create(aUserJSON);
    finally
      aUserJSON.Free;
    end;
  end;

  { The filter trains once per verdict, on the text the card quotes }
  procedure Train(aIsSpam: Boolean);
  begin
    if aHasText then
      _SpamFilterWorker.Train(Current, aIsSpam);
  end;

  { True when a stored message row backs the spam verdict on the source post:
    its rollback is the moderators' business and undoes the author's mark
    together with the ban }
  function MarkBackedByMessage: Boolean;
  begin
    Result:=(aChatID<>0) and (aMsgID<>0) and ORM.GetMessage(aChatID, aMsgID) and
      (ORM.Message.IsSpam=_msSpam);
  end;

begin
  if not TryStrToInt64(NPar(2), aChatID) then
    Exit;
  if not TryStrToInt(NPar(3), aMsgID) then
    Exit;
  if not TryStrToInt64(NPar(4), aUserID) then
    Exit;
  aMarker:=NPar(5);
  aKeyToken:=NPar(6);
  aHasText:=(NPar(7)=_dtTxt) and Assigned(ACallback.Message);
  { A chat origin is keyed by the source post, everything else by the
    content hash the card carries }
  if (aChatID<>0) and (aMsgID<>0) then
  begin
    aKey:=ForwardChatKey(aChatID, aMsgID);
    aKeyToken:='-';
  end
  else begin
    aKey:=aKeyToken;
    if Length(aKey)<>16 then
    begin
      { A card without a content key predates the claims }
      Toast(_sFrwrdStale);
      Bot.UpdateProcessed:=True;
      Exit;
    end;
  end;
  Bot.UpdateProcessed:=True;
  if aMarker=_dtRC then
  begin
    AskRollbackConfirmation(_sCnfrmtnRlbckFrwrd, RouteCmdForwardUndo(aChatID, aMsgID, aUserID, False,
      aKeyToken, aHasText));
    Exit;
  end;
  aRate:=ORM.UserByID(ACallback.From.ID).Rate;
  aDefenderStatus:=DefenderStatusOf(aRate, Conf.PatrolRate, Conf.GuardRate);
  { Guards carry the verdict right everywhere, moderators inside the chat
    the content ties to: the source chat, or a chat the author was seen
    joining when Telegram named no source }
  aCanVerdict:=aDefenderStatus>=dsGuard;
  if not aCanVerdict then
    if (aChatID<>0) and (aMsgID<>0) then
      aCanVerdict:=ORM.IsModerator(aChatID, ACallback.From.ID)
    else
      aCanVerdict:=ORM.IsModeratorOfMember(ACallback.From.ID, aUserID);
  if aUserID<>0 then
  begin
    aName:=ORM.UserByID(aUserID).Name;
    if aName.IsEmpty then
      aName:='#'+aUserID.ToString;
  end
  else
    aName:=EmptyStr;
  { Only under the text marker is the card text the pure forwarded content:
    the media cards carry the identity line the filter must never see }
  if aHasText then
    Current.InspectedMessage:=ACallback.Message.Text
  else
    Current.InspectedMessage:=EmptyStr;
  if aMarker=_dtR then
  begin
    { The Undo entry of a spam verdict: the confirmation it sat on goes away
      and the verdict stored under the key is overturned }
    if Assigned(ACallback.Message) then
      Bot.deleteMessage(ACallback.Message.MessageId);
    if not aCanVerdict then
      Toast(_sFrwrdNoVrdct)
    else
      case ORM.ApplyVerdict(aKey, False, ACallback.From.ID) of
        voFinal:
          if ORM.Verdict.IsSpam<>_msNotSpam then
          begin
            Toast(_sFrwrdVrdctFnl);
            Exit;
          end;
        voNew, voOverturn:
          begin
            Train(False);
            if aUserID<>0 then
            begin
              ORM.SaveUserSpamStatus(aUserID, aName, False);
              Bot.sendMessage(Bot.CurrentUser.ID, _sFrwrdUnmrkd);
            end;
          end;
      end;
    Exit;
  end;
  aIsSpam:=aMarker='1';
  if not (aIsSpam or (aMarker='0')) then
    Exit;
  Bot.Logger.Info(Format('Forward %s: key %s, author #%d, user #%d', [
    IfThen(aCanVerdict, 'verdict', 'claim'), IfThen(aIsSpam, 'spam', 'ham'), aUserID,
    ACallback.From.ID]));
  if not aCanVerdict then
  begin
    { Without the verdict right the press is a claim: it trains nothing and
      is rated by the verdict on the same content }
    if aIsSpam and (aUserID=0) then
    begin
      Toast(_sFrwrdNoAth);
      Exit;
    end;
    aLabel:=_sFrwrdClmDne;
    case ORM.SaveClaim(aKey, ACallback.From.ID, aUserID, aChatID, aMsgID, aIsSpam) of
      scPending:
        if aIsSpam then
          Toast(_sFrwrdClmSpm)
        else
          Toast(_sFrwrdClmHam);
      scUnchanged:
        Toast(_sFrwrdClmDne);
      scSettled:
        { The verdict in force decided the claim on the spot }
        if ORM.Claim.Status=_csConfirmed then
        begin
          aLabel:=_sFrwrdClmCnfmd;
          Toast(aLabel);
        end
        else begin
          aLabel:=_sFrwrdClmRftd;
          Toast(aLabel);
        end;
    end;
    ReplaceCardKeyboard(aLabel);
    Exit;
  end;
  if aIsSpam then
  begin
    if aUserID=0 then
    begin
      { A chat origin without the author (a post sent on behalf of the chat):
        nothing to attribute the mark to }
      Toast(_sFrwrdNoAth);
      Exit;
    end;
    Current.Complainant:=ACallback.From;
    Current.ComplainantRate:=aRate;
    if (aChatID<>0) and (aMsgID<>0) and ORM.IsModerator(aChatID, ACallback.From.ID) then
    begin
      { A tracked chat behind the origin: the whole complaint machinery runs
        with the forwarder as the complainant, exactly like /spam }
      aAuthor:=nil;
      aChatObj:=nil;
      try
        if not Bot.getChat(aChatID, aChatObj) then
        begin
          Toast(_sFrwrdNoChat);
          Exit;
        end;
        aAuthor:=CreateInspectedAuthor;
        Current.InspectedChat:=aChatObj;
        Current.InspectedUser:=aAuthor;
        Current.InspectedMessageID:=aMsgID;
        aIsNewbie:=ORM.IsNewbieInChat(aChatID, aUserID);
        aSpamStatus:=_msUnknown;
        if aIsNewbie or (aDefenderStatus>=dsGuard) then
          aSpamStatus:=_msSpam;
        aCanBeSilent:=aIsNewbie and (aDefenderStatus>=dsGuard);
        if aSpamStatus=_msSpam then
          { The complaint itself is the verdict }
          case ORM.ApplyVerdict(aKey, True, ACallback.From.ID) of
            voNew, voOverturn: Train(True);
          end;
        aCauses:=Current.ProcessComplaint(aCanBeSilent, aSpamStatus);
        if aSpamStatus=_msSpam then
        begin
          { The verdict executor hears of a failed ban right on his tap }
          ReportActionFailure(Bot, ORM, NewFailure(aChatID, aUserID, aMsgID, aCauses,
            ACallback.From.ID, ACallback.ID));
          ChangeKeyboardAfterCheckedOut(True, aUserID, aName, False,
            RouteCmdSpamLastChecking(aChatID, aMsgID, True))
        end
        else begin
          { The moderators of the source chat pass the verdict on their card }
          Toast(_sFrwrdFlD);
          ChangeKeyboardAfterCheckedOut(False, aUserID, aName);
        end;
      finally
        { TCurrentEvent holds the inspected objects by pointer only: the update
          objects own them in the group flow, so the locally created pair is
          freed here }
        aAuthor.Free;
        aChatObj.Free;
      end;
    end
    else begin
      { No source chat of his own behind the origin: the verdict marks the
        author the way a moderator verdict would. A verdict already in force
        spares the filter a second training and the claims a second settling }
      case ORM.ApplyVerdict(aKey, True, ACallback.From.ID) of
        voFinal:
          if ORM.Verdict.IsSpam<>_msSpam then
          begin
            Toast(_sFrwrdVrdctFnl);
            Exit;
          end;
        voNew, voOverturn:
          Train(True);
      end;
      ORM.SaveUserSpamStatus(aUserID, aName);
      Bot.sendMessage(Bot.CurrentUser.ID, _sFrwrdMrkd);
      ChangeKeyboardAfterCheckedOut(True, aUserID, aName, False,
        RouteCmdForwardUndo(aChatID, aMsgID, aUserID, True, aKeyToken, aHasText));
    end;
  end
  else begin
    { The not-spam verdict trains the filter on ham and settles the claims
      the other way; overturning a spam verdict also takes back the mark it
      left, unless a stored message backs it and the moderators roll it back }
    case ORM.ApplyVerdict(aKey, False, ACallback.From.ID) of
      voFinal:
        if ORM.Verdict.IsSpam<>_msNotSpam then
        begin
          Toast(_sFrwrdVrdctFnl);
          Exit;
        end;
      voDuplicate:
        Toast(_sFrwrdVrdctDne);
      voNew:
        begin
          Train(False);
          Toast(_sFrwrdTrnd);
        end;
      voOverturn:
        begin
          Train(False);
          if (aUserID<>0) and not MarkBackedByMessage then
          begin
            ORM.SaveUserSpamStatus(aUserID, aName, False);
            Bot.sendMessage(Bot.CurrentUser.ID, _sFrwrdUnmrkd);
          end;
        end;
    end;
    if aUserID<>0 then
      ChangeKeyboardAfterCheckedOut(False, aUserID, aName)
    else
      { An anonymous post names no user to link: the card only shows the
        verdict is in }
      ReplaceCardKeyboard(_sFrwrdVrdctDne);
  end;
end;

function TAdminHelper.GetBotORM: TBotORM;
begin
  if FBotORM=nil then
  begin
    FBotORM:=TBotORM.Create(Conf.AdminHelperDB);
    FBotORM.LogFileName:='action_sql_db.log';
  end;
  Result:=FBotORM;
end;

function TAdminHelper.GetCurrent: TCurrentEvent;
begin
  if FCurrent=nil then
    FCurrent:=TCurrentEvent.Create(Bot, ORM);
  Result:=FCurrent;
end;

procedure TAdminHelper.SendComplaint;
var
  aCauses: TNotifyCauses;
  aSpamStatus, aRate: Integer;
  aIsNewbie, aCanBeSilentBan: Boolean;
  aDefenderStatus: TDefenderStatus;
begin
  aSpamStatus:=_msUnknown;
  aIsNewbie:=ORM.IsNewbieInChat(Current.InspectedChat.ID, Current.InspectedUser.ID);
  aRate:=ORM.UserByID(Current.Complainant.ID).Rate;
  aDefenderStatus:=DefenderStatusOf(aRate, Conf.PatrolRate, Conf.GuardRate);
  if aDefenderStatus>=dsPatrol then
    if aIsNewbie or (aDefenderStatus>=dsGuard) then
    begin
      aSpamStatus:=_msSpam;
      if not Current.InspectedMessage.IsEmpty then
        _SpamFilterWorker.Train(Current, True);
    end;
  aCanBeSilentBan:=aIsNewbie and (aDefenderStatus>=dsGuard);
  Current.ComplainantRate:=aRate;
  aCauses:=Current.ProcessComplaint(aCanBeSilentBan, aSpamStatus);
  { The complainant whose report executed the verdict hears of a failed ban
    in the private chat: his report came without a callback to alert }
  if aSpamStatus=_msSpam then
    ReportActionFailure(Bot, ORM, NewFailure(Current.InspectedChat.ID, Current.InspectedUser.ID,
      Current.InspectedMessageID, aCauses, Current.Complainant.ID, EmptyStr));
  { A complaint that is a verdict in its own right also decides the claims
    filed on a forward of the message; one waiting for the moderators does
    not yet }
  if aSpamStatus=_msSpam then
    ORM.ApplyVerdict(ForwardChatKey(Current.InspectedChat.ID, Current.InspectedMessageID), True,
      Current.Complainant.ID);
end;

procedure TAdminHelper.RollbackErroneousBan(aInspectedChat, aInspectedUser, aExecutor: Int64;
  aInspectedMessage: Integer; const aInspectedUserName: String);
begin
  { Roll back the ratings due the eroneous user banning }
  ORM.UpdateRatings(aInspectedChat, aInspectedMessage, True, True, aExecutor);
  Bot.unbanChatMember(aInspectedChat, aInspectedUser, True);    
  Bot.sendMessage(Bot.CurrentUser.ID, _sBnRlbck);
  ORM.ModifyMessage(False, aExecutor);
  { Resave inspected user as a non spammer }
  ORM.SaveUserSpamStatus(aInspectedUser, aInspectedUserName, False);
  { The rollback establishes the message was not spam: the claims filed on a
    forward of it are confirmed, the rewards their refutation gave return }
  ORM.ApplyVerdict(ForwardChatKey(aInspectedChat, aInspectedMessage), False, aExecutor);
end;

procedure TAdminHelper.RollbackErroneousReaction(aInspectedChat, aInspectedUser: Int64;
  const aInspectedUserName: String);
begin
  { The reaction verdict touches no ratings, so only the ban state is undone:
    the verdict row is flipped, the user is unbanned and no longer marked as
    a global spammer }
  ORM.ModifyReaction(False);
  Bot.unbanChatMember(aInspectedChat, aInspectedUser, True);
  Bot.sendMessage(Bot.CurrentUser.ID, _sRctnRlbck);
  ORM.SaveUserSpamStatus(aInspectedUser, aInspectedUserName, False);
end;

procedure TAdminHelper.RollbackErroneousJoin(aInspectedChat, aInspectedUser: Int64);
var
  aName: String;
begin
  aName:=ORM.UserByID(aInspectedUser).Name;
  if aName.IsEmpty then
    aName:='#'+aInspectedUser.ToString;
  Bot.unbanChatMember(aInspectedChat, aInspectedUser, True);
  Bot.sendMessage(Bot.CurrentUser.ID, _sJnRlbck);
  ORM.SaveUserSpamStatus(aInspectedUser, aName, False);
end;

procedure TAdminHelper.TryRollbackErroneousBan(aInspectedChat: Int64; aInspectedMessage: Integer;
  const aCallbackID: String; aCallbackMessageID: Integer);
begin
  if not ORM.GetMessage(aInspectedChat, aInspectedMessage) then
  begin
    { A stale card can only mean the action is long undone or never stored:
      tell the moderator instead of dropping the tap silently }
    Bot.answerCallbackQuery(aCallbackID, _sBnAlrdyRlbck, False, EmptyStr, 1000);
    Exit;
  end;
  if ORM.Message.IsSpam=_msNotSpam then
  begin
    Bot.answerCallbackQuery(aCallbackID, _sBnAlrdyRlbck, False, EmptyStr, 1000);
    Exit;
  end;
  Bot.deleteMessage(aCallbackMessageID);
  RollbackErroneousBan(aInspectedChat, ORM.Message.User, ORM.Message.Executor, aInspectedMessage, ORM.Message.UserName);
end;

procedure TAdminHelper.TryRollbackErroneousReaction(aInspectedChat, aInspectedUser: Int64;
  const aCallbackID: String; aCallbackMessageID: Integer);
begin
  if not ORM.GetReaction(aInspectedChat, aInspectedUser) then
  begin
    { A stale card: the reaction row it was keyed by is gone }
    Bot.answerCallbackQuery(aCallbackID, _sBnAlrdyRlbck, False, EmptyStr, 1000);
    Exit;
  end;
  if ORM.Reaction.IsSpam=_msNotSpam then
  begin
    Bot.answerCallbackQuery(aCallbackID, _sBnAlrdyRlbck, False, EmptyStr, 1000);
    Exit;
  end;
  Bot.deleteMessage(aCallbackMessageID);
  RollbackErroneousReaction(aInspectedChat, aInspectedUser, ORM.Reaction.UserName);
end;

procedure TAdminHelper.TryRollbackErroneousJoin(aInspectedChat, aInspectedUser: Int64;
  const aCallbackID: String; aCallbackMessageID: Integer);
begin
  { A join ban leaves no message row: the spammer mark it set is the only
    state to check, so a second tap answers instead of unmarking again }
  if ORM.UserByID(aInspectedUser).Spammer<>_msSpam then
  begin
    Bot.answerCallbackQuery(aCallbackID, _sBnAlrdyRlbck, False, EmptyStr, 1000);
    Exit;
  end;
  Bot.deleteMessage(aCallbackMessageID);
  RollbackErroneousJoin(aInspectedChat, aInspectedUser);
end;

procedure TAdminHelper.AdminSpamVerdict(const aIsSpamStr, aCallbackID: String; aInspectedChat, aExecutor: Int64;
  aInspectedMessage: Integer);
var
  aCauses: TNotifyCauses;
  aIsSpam: Boolean;
  aUndoRoute: String;
begin
  if not TryStrToBool(aIsSpamStr, aIsSpam) then
    Exit;
  { Only a spam verdict leaves something to undo: the Not Spam one bans
    nobody, so its card carries no rollback entry }
  if aIsSpam then
    aUndoRoute:=RouteCmdSpamLastChecking(aInspectedChat, aInspectedMessage, True)
  else
    aUndoRoute:=EmptyStr;
  if ORM.GetMessage(aInspectedChat, aInspectedMessage) then
  begin
    if ORM.ModifyMessageIfNotChecked(aIsSpam, aExecutor) then
    begin
      aCauses:=Current.BanOrNotToBan(aInspectedChat, ORM.Message.User,  ORM.Message.UserName, aInspectedMessage,
        aIsSpam, aExecutor);
      { The presser hears of a failed delete or ban right on his tap }
      ReportActionFailure(Bot, ORM, NewFailure(aInspectedChat, ORM.Message.User, aInspectedMessage,
        aCauses, aExecutor, aCallbackID));
      if not Current.InspectedMessage.IsEmpty then
        _SpamFilterWorker.Train(Current, aIsSpam);
      ChangeKeyboardAfterCheckedOut(aIsSpam, ORM.Message.User, ORM.Message.UserName, False, aUndoRoute);
      { The verdict also decides the claims filed on a forward of the message }
      ORM.ApplyVerdict(ForwardChatKey(aInspectedChat, aInspectedMessage), aIsSpam, aExecutor);
    end
    else begin
      { The card is re-rendered in the state the first verdict left it in,
        undo entry included when that state was the ban }
      if ORM.Message.IsSpam=_msSpam then
        aUndoRoute:=RouteCmdSpamLastChecking(aInspectedChat, aInspectedMessage, True)
      else
        aUndoRoute:=EmptyStr;
      ChangeKeyboardAfterCheckedOut(ORM.Message.IsSpam=_msSpam, ORM.Message.User, ORM.Message.UserName,
        False, aUndoRoute);
      Bot.answerCallbackQuery(aCallbackID, _sInspctdMsgWsChckdOt);
    end
  end
  else begin
    Bot.Logger.Error(Format('There is no the message #%d in the chat #%d', [aInspectedMessage, aInspectedChat]));
    if not Current.InspectedMessage.IsEmpty then
      _SpamFilterWorker.Train(Current, aIsSpam);
  end;
end;

procedure TAdminHelper.AdminReactionVerdict(const aIsSpamStr: String; aInspectedChat, aInspectedUser,
  aExecutor: Int64; const aCallbackID: String);
var
  aCauses: TNotifyCauses;
  aIsSpam: Boolean;
begin
  if not TryStrToBool(aIsSpamStr, aIsSpam) then
    Exit;
  if ORM.GetReaction(aInspectedChat, aInspectedUser) then
  begin
    aCauses:=Current.BanReactionSpam(aInspectedChat, ORM.Reaction.User,  ORM.Reaction.UserName, aIsSpam,
      aExecutor);
    { The presser hears of a failed ban right on his tap }
    ReportActionFailure(Bot, ORM, NewFailure(aInspectedChat, ORM.Reaction.User, ORM.Reaction.Message,
      aCauses, aExecutor, aCallbackID));
    { The banned reaction author can be rolled back right on the card }
    if aIsSpam then
      ChangeKeyboardAfterCheckedOut(True, ORM.Reaction.User, ORM.Reaction.UserName,
        False, RouteCmdReactionRollback(aInspectedChat, aInspectedUser, True))
    else
      ChangeKeyboardAfterCheckedOut(False, ORM.Reaction.User, ORM.Reaction.UserName);
  end
  else
    Bot.Logger.Error(Format('There is no the reaction user #%d in the chat #%d', [aInspectedUser, aInspectedChat]));
end;

procedure TAdminHelper.BtClbckMessage(ASender: TObject; ACallback: TCallbackQueryObj);
var
  aMsg: String;

  function MessageProbablyItsSpam: String;
  var
    aSpamProbability, aHamProbability: Extended;
  begin
    if ExtractDelimited(5, ACallback.Data, [' '])='emj' then
      Result:=_sSpmBsEmj
    else begin
      if not TryStrToFloat(ExtractDelimited(3, ACallback.Data, [' ']), aSpamProbability) or
        not TryStrToFloat(ExtractDelimited(4, ACallback.Data, [' ']), aHamProbability) then
        Exit('Error, please write to the developer');
      Current.SpamProbability:=aSpamProbability;
      Current.HamProbability:=aHamProbability;
      Result:=Format(_sDbgSpmInf, [Current.SpamProbability, Current.HamProbability, Current.SpamFactor]);
    end;
  end;

begin
  case ExtractDelimited(2, ACallback.Data, [' ']) of
    _dtUsrPrvcy:    aMsg:='User privacy for one of the buttons restricted';  
    _dtCmplnntIsBt: aMsg:=_sCmplnntIsFldByBt;
    _dtFrwrdClm:   aMsg:=_sFrwrdClmDne;
    _dtPrbblySpm:   aMsg:=MessageProbablyItsSpam;
  else
    aMsg:='The message not defined';
  end;
  Bot.answerCallbackQuery(ACallback.ID, aMsg, True, EmptyStr, 10000);
  Bot.UpdateProcessed:=True;
end;

procedure TAdminHelper.ChangeKeyboardAfterCheckedOut(aIsSpam: Boolean; aInspectedUser: Int64;
  const aInspectedUserName: String; aIsUserPrivacy: Boolean; const aUndoRoute: String);
var
  aReplyMarkup: TReplyMarkup;
  s: String;
begin
  aReplyMarkup:=TReplyMarkup.Create;
  try
    if aIsSpam then
      s:=Format(_sBtnPair, [_sBndUsr, aInspectedUserName])
    else
      s:=Format(_sInspctdUsr, [_sBndUsr, aInspectedUserName]);

    if aIsUserPrivacy then
      aReplyMarkup.CreateInlineKeyBoard.Add.AddButton(s, RouteMsgUsrPrvcy)
    else
      aReplyMarkup.CreateInlineKeyBoard.Add.AddButtonUrl(s, Format(_dTgUsrUrl, [aInspectedUser]));
    { The undo entry survives the privacy fallback below: it is a callback
      button and needs no tg://user URL }
    if not aUndoRoute.IsEmpty then
      aReplyMarkup.CreateInlineKeyBoard.Add.AddButton(_sIsErnsBn, aUndoRoute);
    Bot.editMessageReplyMarkup(Bot.CurrentMessage.ChatId, Bot.CurrentMessage.MessageId, EmptyStr, aReplyMarkup);
  finally
    aReplyMarkup.Free;
  end;
  if not aIsUserPrivacy then
  begin
    aIsUserPrivacy:=(Bot.LastErrorCode=400) and ContainsStr(Bot.LastErrorDescription, _tgErrBtnUsrPrvcyRstrctd);
    if aIsUserPrivacy then
      ChangeKeyboardAfterCheckedOut(aIsSpam, aInspectedUser, aInspectedUserName, True, aUndoRoute);
  end;
end;

procedure TAdminHelper.ComfirmationErroneousBan(aInspectedChat: Int64; aInspectedMessage: Integer);
begin
  AskRollbackConfirmation(_sCnfrmtnRlbckBn, RouteCmdSpamLastChecking(aInspectedChat, aInspectedMessage, False));
end;

procedure TAdminHelper.AskRollbackConfirmation(const aText, aYesRoute: String);
var
  aReplyMarkup: TReplyMarkup;
begin
  aReplyMarkup:=TReplyMarkup.Create;
  try
    aReplyMarkup.CreateInlineKeyBoard.Add.AddButtons([
        'Yes, rollback ban action', aYesRoute,
        'Close: ban was correct', 'spam hide'
      ]);
    Bot.sendMessage(aText, pmMarkdown, False, aReplyMarkup);
  finally
    aReplyMarkup.Free;
  end;
end;

procedure TAdminHelper.ComfirmationRollbackReaction(aInspectedChat, aInspectedUser: Int64);
begin
  AskRollbackConfirmation(_sCnfrmtnRlbckRctn, RouteCmdReactionRollback(aInspectedChat, aInspectedUser, False));
end;

procedure TAdminHelper.ComfirmationRollbackJoin(aInspectedChat, aInspectedUser: Int64);
begin
  AskRollbackConfirmation(_sCnfrmtnRlbckJn, RouteCmdJoinRollback(aInspectedChat, aInspectedUser, False));
end;

procedure TAdminHelper.UpdateModeratorsForChat(aChat, aFrom: Int64);
var
  aModerators: TJSONArray;
  aModeratorIDs: TInt64List;
  aUndeliverable: TInt64List;
  aChatMember: TTelegramChatMember;
  aNames: TStringList;
  m: TJSONEnum;
  aUserID: Int64;
begin
  if not Bot.getChatMember(aChat, aFrom, aChatMember) or
    not (aChatMember.StatusType in [msCreator, msAdministrator]) then
      Exit;
  aModerators:=nil;
  { Fetch the fresh list first: on API failure keep the stored moderators,
    otherwise the chat would be left without any notification receiver }
  if not Bot.getChatAdministrators(aChat, aModerators) then
  begin
    Bot.Logger.Error('UpdateModeratorsForChat. Getting the chat administrators failed');
    Exit;
  end;
  aUndeliverable:=TInt64List.Create;
  try
    { Snapshot who was unreachable before the refresh: their rows are
      recreated below with a clean flag }
    ORM.GetUndeliverableModerators(aChat, aUndeliverable);
    try
      aModeratorIDs:=TInt64List.Create;
      try
        aModeratorIDs.Capacity:=aModerators.Count;
        for m in aModerators do
          with (m.Value as TJSONObject).Objects['user'] do
            if not Booleans['is_bot'] then
            begin
              aUserID:=Int64s['id'];
              aModeratorIDs.Add(aUserID);
              ORM.SaveUserSpamStatus(aUserID, Strings['first_name'], False);
            end;
        ORM.ClearModeratorsForChat(aChat);
        try
          ORM.AddChatMembers(aChat, True, aModeratorIDs);
        except
          on E: Exception do
            Bot.Logger.Error('UpdateModeratorsForChat. '+e.ClassName+': '+e.Message);
        end;
      finally
        aModeratorIDs.Free;
      end;
    finally
      aModerators.Free;
    end;
    { Tell the invoker which admins will still not receive anything until
      they open the chat with the bot }
    if aUndeliverable.Count>0 then
    begin
      aNames:=TStringList.Create;
      try
        for aUserID in aUndeliverable do
          aNames.Add(Format('%s (#%d)', [ORM.UserByID(aUserID).Name, aUserID]));
        Bot.sendMessage(aFrom, Format(_sUndeliverableAdmins, [aNames.Text]));
      finally
        aNames.Free;
      end;
    end;
  finally
    aUndeliverable.Free;
  end;
end;

function TAdminHelper.SetBotCommands: Boolean;

  procedure SetScope(const aCmds, aCmdsRu: TBotCommandArray; aScopeType: TCommandScopeType);
  var
    aScope: TBotCommandScope;
  begin
    aScope:=TBotCommandScope.Create;
    try
      aScope.ScopeType:=aScopeType;
      Result:=Bot.setMyCommands(aCmds, aScope) and Bot.setMyCommands(aCmdsRu, aScope, 'ru');
    finally
      aScope.Free;
    end;
  end;

var
  aGroupCmds, aGroupCmdsRu, aPrivateCmds, aPrivateCmdsRu: TBotCommandArray;
begin
  Result:=False;
  aGroupCmds:=TBotCommandArray.Create;
  aGroupCmdsRu:=TBotCommandArray.Create;
  aPrivateCmds:=TBotCommandArray.Create;
  aPrivateCmdsRu:=TBotCommandArray.Create;
  try
    aGroupCmds.AddCommand(_dSpm, _CmdSpamDscrEn);
    aGroupCmds.AddCommand('update', _CmdUpdTxDscrEn);
    aGroupCmdsRu.AddCommand(_dSpm, _CmdSpamDscrRu);
    aGroupCmdsRu.AddCommand('update', _CmdUpdTxDscrRu);
    aPrivateCmds.AddCommand('settings', _CmdSttngsDscrEn);
    aPrivateCmds.AddCommand('help', _CmdHlpDscrEn);
    aPrivateCmdsRu.AddCommand('settings', _CmdSttngsDscrRu);
    aPrivateCmdsRu.AddCommand('help', _CmdHlpDscrRu);
    SetScope(aGroupCmds, aGroupCmdsRu, stAllGroupChats);
    if Result then
      SetScope(aPrivateCmds, aPrivateCmdsRu, stAllPrivateChats);
    if not Result then
      Bot.Logger.Error('setMyCommands failed: '+Bot.LastErrorDescription);
  finally
    aGroupCmds.Free;
    aGroupCmdsRu.Free;
    aPrivateCmds.Free;
    aPrivateCmdsRu.Free;
  end;
end;

constructor TAdminHelper.Create;
begin
  BotConfig:=Conf.AdminHelperBot;
  inherited Create;
  Bot.Logger:=TEventLog.Create(nil);
  Bot.Logger.LogType:=ltFile;
  Bot.Logger.AppendContent:=True;
  Bot.BotUsername:=BotConfig.Telegram.UserName;
  Bot.Logger.FileName:=_LogDir+Bot.BotUsername+'.log';

  Bot.LogDebug:=BotConfig.Debug or Conf.Debug.Enabled;

  Bot.OnReceiveChatMemberUpdated:=@BtRcvChatMemberUpdated;
  Bot.OnReceiveMessage:=@BtRcvMessage;
  Bot.OnReceiveMessageReaction:=@BtRcvReaction;
  Bot.CommandHandlers['/'+_dSpm]:=@BtCmndSpam;
  Bot.CallbackHandlers['m']:=@BtClbckMessage;
  Bot.CallbackHandlers[_dSpm]:=@BtClbckSpam;
  Bot.CallbackHandlers[_dFSpm]:=@BtClbckFSpm;
  Bot.CallbackHandlers[_dSttngs]:=@BtClbckSettings;
  Bot.CallbackHandlers[_dGrpSet]:=@BtClbckGroupSettings;
  Bot.CallbackHandlers[_dSetBack]:=@BtClbckSettingsBack;
  Bot.CallbackHandlers[_dJnSpm]:=@BtClbckJoinSpam;
  Bot.CallbackHandlers[_dRghts]:=@BtClbckRights;
  Bot.CommandHandlers['/update']:=@BtCmndUpdate;
  Bot.CommandHandlers['/check']:=@BtCmndCheck;
  Bot.CommandHandlers['/settings']:=@BtCmndSettings;
  Bot.CommandHandlers['/savefilter']:=@BtCmndSaveFilters;

  Bot.StartText:=_sStartText;
  Bot.HelpText:=_sHelpText;

end;

destructor TAdminHelper.Destroy;
begin
  FCurrent.Free;
  FBotORM.Free;
  Bot.Logger.Free;
  inherited Destroy;
end;

procedure TAdminHelper.Post;
begin
  try
    Bot.Token:=Variables.Values['token'];
    if SameStr(Bot.Token, BotConfig.Telegram.Token) then
    begin
      if not _CommandsSet then
      begin
        EnterCriticalSection(_CommandsLock);
        try
          if (not _CommandsSet) and (Now>=_CommandsNextTry) then
          begin
            if SetBotCommands then
              _CommandsSet:=True
            else
              _CommandsNextTry:=IncSecond(Now, _CommandsRetryDelaySec);
          end;
        finally
          LeaveCriticalSection(_CommandsLock);
        end;
      end;
      inherited Post
    end
    else
      HttpResponse.Code:=404;
  except
    on E: Exception do
    begin
      Bot.Logger.Error('['+Self.ClassName+'] '+e.ClassName+': '+e.Message);
      { Access violations and invalid pointers mean damaged process memory:
        every further request dies the same way until the daemon is restarted.
        Self-terminate instead of serving a broken instance for hours; systemd
        restarts the service (Restart=on-failure) into a clean process }
      if (E is EAccessViolation) or (E is EInvalidPointer) then
        MemoryFaultRegistered(Self.ClassName, IntToHex(PtrUInt(ExceptAddr), 16));
    end;
  end;
end;

initialization
  InitCriticalSection(_CommandsLock);
  TAdminHelper.Register('/adminhelper/:token/');

finalization
  DoneCriticalSection(_CommandsLock);

end.
