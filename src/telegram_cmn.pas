unit telegram_cmn;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, tgtypes, tgsendertypes, adminhelper_orm, spamfilter, telegram_failures
  ;

type

  TDefenderStatus = (dsUnknown, dsStandard, dsPatrol, dsGuard);

  { TCurrentEvent }

  TCurrentEvent = class
  private
    FBot: TTelegramSender;
    FComplainant: TTelegramUserObj;
    FBotORM: TBotORM;
    FComplainantRate: Integer;
    FContentType: TContentType;
    FEmojiMarker: Boolean;
    FInspectedIsNewbie: Boolean;
    FIsExternalReply: Boolean;
    FInspectedChat: TTelegramChatObj;
    FInspectedMessage: String;
    FInspectedMessageID: Integer;
    FInspectedUser: TTelegramUserObj;
    FNewReactions: TTelegramReactionTypeList;
    FNewbieKnown: Boolean;
    FSpamProbability, FHamProbability: Double;
    function GetInspectedIsNewbie: Boolean;
  protected
    property Bot: TTelegramSender read FBot;
    property ORM: TBotORM read FBotORM;
  public
    procedure AddMessage(aIsReaction: Boolean = False);
    procedure AssignInspectedFromMsg(aMessage: TTelegramMessageObj);
    procedure AssignInspectedFromRctn(aReactionUpdated: TTelegramMessageReactionUpdated);
    { The spam verdict: deletes the message and bans its author, ratings and
      the spammer mark first. Returns everything the two calls failed with,
      nrNone included; aExecutor is who passed the verdict, 0 for the bot's
      own decision - it rides in the context log line }
    function BanOrNotToBan(aInspectedChat, aInspectedUser: Int64; const aInspectedUserName: String;
      aInspectedMessage: LongInt; aIsSpam: Boolean; aExecutor: Int64 = 0): TNotifyCauses;
    function BanReactionSpam(aInspectedChat, aInspectedUser: Int64; const aInspectedUserName: String;
      aIsSpam: Boolean; aExecutor: Int64 = 0): TNotifyCauses;
    constructor Create(aBot: TTelegramSender; aBotORM: TBotORM);
    { The complaint machinery of an incoming report: stores the row, tells
      the moderators when it is the first complaint and executes the instant
      verdict. Returns what the verdict's calls failed with, empty when no
      ban was attempted }
    function ProcessComplaint(aCanBeSilentBan: Boolean; aSpamStatus: Integer): TNotifyCauses;
    procedure ProcessSpamReaction(aCanBeSilentBan: Boolean; aSpamStatus: Integer);
    function IsGroup: Boolean;
    procedure ClassifyMessage(aSpamFilter: TSpamFilter);
    procedure TrainFromMessage(aSpamFilter: TSpamFilter; aIsSpam: Boolean);
    function SpamFactor: Double;
    procedure SendMessagesToAdmins(aIsDefinitlySpam: Boolean; aIsPreventively: Boolean = False;
      aIsReaction: Boolean = False);
    procedure SendToModerator(aModerator: Int64; aIsDefinitelySpam, aIsPreventively: Boolean;
      var aIsUserPrivacy: Boolean; aIsReaction: Boolean = False);
    { Announces the freshly joined member (the inspected one) to the moderators
      who opted in for the per-group new-members notifications; the known
      global spammers are reported by the preventive-ban path instead }
    procedure NotifyNewMember;
    property ContentType: TContentType read FContentType write FContentType;
    property IsExternalReply: Boolean read FIsExternalReply write FIsExternalReply;
    property InspectedChat: TTelegramChatObj read FInspectedChat write FInspectedChat;
    property InspectedUser: TTelegramUserObj read FInspectedUser write FInspectedUser;
    { The inspected user joined this chat within NewbieDays; resolved by ORM
      on the first use and cached for the whole event }
    property InspectedIsNewbie: Boolean read GetInspectedIsNewbie;
    property InspectedMessage: String read FInspectedMessage write FInspectedMessage;
    property InspectedMessageID: Integer read FInspectedMessageID write FInspectedMessageID;
    property Complainant: TTelegramUserObj read FComplainant write FComplainant;
    { The complainant rating for the moderation card; negative = not known }
    property ComplainantRate: Integer read FComplainantRate write FComplainantRate;
    property SpamProbability: Double read FSpamProbability write FSpamProbability;
    property HamProbability: Double read FHamProbability write FHamProbability;
{ If the message seems to be spam due mass emojies in it }
    property EmojiMarker: Boolean read FEmojiMarker write FEmojiMarker;
{ The propery stores emojies list from a TelegramMessageRection update.
  Do not frees the list in this class. This is just pointer from the telegram update object}
    property NewReactions: TTelegramReactionTypeList read FNewReactions write FNewReactions;
  end;

function RouteCmdSpam(aChat: Int64; aMsg: Integer; IsSpam: Boolean): String;
function RouteCmdReaction(aChat, aUser: Int64; IsSpam: Boolean): String;
function RouteCmdSpamLastChecking(aChat: Int64; aMsg: Integer; IsConfirmation: Boolean): String;
{ The /settings flag: the last token is the desired NotifyOn state, 1 or 0 }
function RouteCmdNotify(aChat: Int64; aOn: Boolean): String;
{ Opens the per-group settings screen of the /settings message }
function RouteCmdGroupSettings(aChat: Int64): String; overload;
{ The flag toggle on the per-group screen: returns to that screen redrawn }
function RouteCmdGroupSettings(aChat: Int64; aOn: Boolean): String; overload;
{ The new-members toggle on the per-group screen: the trailing marker selects
  the join flag, the plain form keeps controlling the notification flag }
function RouteCmdGroupSettingsJoin(aChat: Int64; aOn: Boolean): String;
{ The Spam button of the new-member notification: bans the just-joined user }
function RouteCmdJoinSpam(aChat, aUser: Int64): String;
{ The Undo entry of a spam-reaction card: rolls the reaction author's ban
  back; the trailing reaction marker routes the callback through the
  reaction handlers; the confirmation form asks before acting }
function RouteCmdReactionRollback(aChat, aUser: Int64; IsConfirmation: Boolean): String;
{ The Undo entry of the new-member cards: rolls the join ban back; the
  confirmation form asks before acting, the plain one performs the rollback }
function RouteCmdJoinRollback(aChat, aUser: Int64; IsConfirmation: Boolean): String;
{ The content key of a forward with a chat origin: the source post itself }
function ForwardChatKey(aChat: Int64; aMsg: Integer): String;
{ The content key of a forward with a user origin, where Telegram names no
  source post: a 16-digit hash of the text (of the media file id when there
  is no text), so that the same message forwarded by different people is one
  content; empty when there is nothing to key by }
function ForwardContentHash(const aText, aMedia: String): String;
{ Reads the forward origin Telegram attached to the message: the chat origin
  (posts sent on behalf of a chat, channels) carries the source chat and the
  message id, the user origin only the author. Both objects absent means the
  author hid the forwarding details: such a report cannot be attributed and
  the caller answers with the hint instead of the verdict card. aKey is the
  content key the claims and verdicts are stored under: empty for a chat
  origin, where ForwardChatKey derives it from the identity. aHasText is
  True when the message carries text or a caption the filter can train on }
function ForwardReportIdentity(aMessage: TTelegramMessageObj; out aChat, aUser: Int64;
  out aMsgID: Integer; out aKey: String; out aHasText: Boolean): Boolean;
{ The verdict buttons of a forwarded spam report: the source identity rides
  in the (chat, message, user) triple, zeroed where the forward origin does
  not carry it, followed by the content key (a dash for a chat origin, whose
  key derives from the identity); the trailing text marker tells the handler
  the card text is the pure forwarded content and safe to train the filter on }
function RouteCmdForwardSpam(aChat, aMsg, aUser: Int64; IsSpam: Boolean; const aKey: String = '';
  aHasText: Boolean = False): String;
{ The Undo entry of a forwarded report that only marked the author: the
  confirmation form asks before acting, the plain one overturns the verdict }
function RouteCmdForwardUndo(aChat, aMsg, aUser: Int64; IsConfirmation: Boolean;
  const aKey: String = ''; aHasText: Boolean = False): String;
{ The pressed state of a report card that only filed a claim: the button
  repeats the answer given to the press }
function RouteMsgForwardClaim: String;
{ Telegram rejects texts over 4096 characters: the quoted forward text is
  clipped to a safe size on a UTF-8 codepoint boundary, since a byte cut
  through a multi-byte sequence would fail the API call }
function ClipForwardText(const aText: String): String;
{ Returns from the per-group screen to the general settings list }
function RouteCmdSettingsBack: String;
{ The Hide entry of the group's admin-rights notice: deletes the notice, a
  fresh failure inside the window posts a fresh one }
function RouteCmdRightsHide(aChat: Int64): String;
function RouteMsgUsrPrvcy: String;
function RouteMsgCmplnntIsBt(): String;
function RouteMsgPrbblySpm(aSpamProbability, aHamProbability: Double; aIsEmojiMarker: Boolean = False): String;
function BuildMsgUrl(aChat: TTelegramChatObj; aMsgID: Integer = 0): String;
function DefenderStatusOf(aRate, aPatrolRate, aGuardRate: Integer): TDefenderStatus;
function DefenderMark(aStatus: TDefenderStatus): String;
function DefenderStatusText(aStatus: TDefenderStatus): String;
{ Short caption suffix showing the rank mark and the rate; empty for ordinary members }
function DefenderTag(aRate, aPatrolRate, aGuardRate: Integer): String;
{ Human-readable text about the points left to the next rank; empty for Guards }
function NextRankHint(aRate, aPatrolRate, aGuardRate: Integer): String;

const
  _sBtnPair='%s: %s';
  _dTgUsrUrl='tg://user?id=%d';
  _tgErrBtnUsrPrvcyRstrctd='Bad Request: BUTTON_USER_PRIVACY_RESTRICTED';  
  _dtUsrPrvcy=   'UsrPrvcy';
  _dtCmplnntIsBt='CmplnntIsBt'; 
  _dtPrbblySpm=  'PrbblySpm';
  _dSpm =        'spam';
  _dSttngs =     'set'; { callback route of the /settings notification flag }
  _dGrpSet =     'gset'; { callback route of the per-group settings screen }
  _dSetBack =    'setb'; { callback route back to the settings list }
  _dJnSpm =      'jspam'; { callback route: ban a just-joined member as spam }
  _dRghts =      'rights'; { callback route: the group's admin-rights notice }
  _dRctn =       'reaction';
  _dtR=          'r';  // rollback ban action
  _dtRC=         'rc'; // confirmation of rollback ban action
  _dtJn=         'jn'; // selects the new-members flag on the per-group screen
  _dtHide=       'hide'; // the Hide press of the group's rights notice
  _dFSpm=        'fspam'; { callback route: a forwarded spam report }
  _dtTxt=        't'; // the card text is the pure forwarded content
  _dtFrwrdClm=   'FrwrdClm'; { info route: the card shows a filed claim }

resourcestring
  _sInspctdUsr='Inspected user';
  _sBndUsr=    'Banned user';
  { Shared by the pre-verdict Undo entries and the after-verdict ones: any
    keyboard a keyboard-rendering unit builds must reach it }
  _sIsErnsBn=  'Is this erroneous ban?';
  _sLvlStndrd= 'Standard';
  _sLvlPatrol= 'Patrol';
  _sLvlGrd=    'Guard';
  _sNxtRnk=    'Points to the next status %s: %d';

implementation

uses
  StrUtils, tgutils, adminhelper_conf, emojiutils, rights_notice
  ;

resourcestring
  _sPrvntvlyBnd= 'The user #`%0:d` [%1:s](tg://user?id=%0:d) was preventively banned';
  _sNwMmbr=      'New member';
  _sNwMmbrJnd=   'New member in [%2:s](%3:s): #`%0:d` [%1:s](tg://user?id=%0:d)';
  _sSpmRctn=     'Spam reaction';
  _sIsThsRctnSpm='Is this reaction spam? Emojies: %s';
  _sInspctdMsg=  'Inspected message';
  _sCmplnnt=     'Complainant';
  _sMybItsSpm=   '"Probably it''s a spam". More info...';
  _sMybItsNtSpm= '"Probably it''s not a spam". More info...';
  _sInspctdMsgHsDlt=    'The message was successfully deleted and the spammer was banned';
  _sInspctdMsgIsNtSpm=  'The message is marked as NOT spam. Erroneous complaint';
  _sSpmRctnBnd=         'The reaction author has been banned';
  _sSpmRctnIsNtSpm=     'The reaction is marked as NOT spam. The user was unbanned';

const
  _emjbot='🤖';
  _emjInfrmtn='ℹ️';
  _emjMonocle='🧐';
  _emjSheriff='🛡';
  _emjPatrol='🚓';
  _emjNewbie='🆕';

  _tgErrChatNotFound='chat not found';
  _tgErrBotBlocked='blocked by the user';
  _tgErrBotCantInit='can''t initiate conversation';

{ The moderator never opened the chat with the bot or blocked it:
  sending to him fails and will keep failing until he opens the chat }
function MessageUnreachable(aBot: TTelegramSender): Boolean;
begin
  { Explicit comparisons: FPC sets hold only 0..255, "[400,403]" is not usable }
  Result:=((aBot.LastErrorCode=400) or (aBot.LastErrorCode=403)) and
    (ContainsStr(aBot.LastErrorDescription, _tgErrChatNotFound) or
     ContainsStr(aBot.LastErrorDescription, _tgErrBotBlocked) or
     ContainsStr(aBot.LastErrorDescription, _tgErrBotCantInit));
end;

var
  _sBtnBtCmplnnt: String;


function RouteCmdSpam(aChat: Int64; aMsg: Integer; IsSpam: Boolean): String;
begin
  Result:=_dSpm+' '+aChat.ToString+' '+aMsg.ToString+' '+IsSpam.ToString;
end;

function RouteCmdReaction(aChat, aUser: Int64; IsSpam: Boolean): String;
begin
  Result:=_dSpm+' '+aChat.ToString+' '+aUser.ToString+' '+IsSpam.ToString+' '+'r';
end;

function RouteCmdSpamLastChecking(aChat: Int64; aMsg: Integer; IsConfirmation: Boolean): String;
var
  aSym: String;
begin
  if IsConfirmation then
    aSym:=_dtRC
  else
    aSym:=_dtR;
  Result:=_dSpm+' '+aChat.ToString+' '+aMsg.ToString+' '+aSym;
end;

{ Ord(Boolean) gives the stable '1'/'0' form: FPC BoolToStr yields '-1'/0 }
function RouteCmdNotify(aChat: Int64; aOn: Boolean): String;
begin
  Result:=_dSttngs+' '+aChat.ToString+' '+Ord(aOn).ToString;
end;

function RouteCmdGroupSettings(aChat: Int64): String;
begin
  Result:=_dGrpSet+' '+aChat.ToString;
end;

function RouteCmdGroupSettings(aChat: Int64; aOn: Boolean): String;
begin
  Result:=_dGrpSet+' '+aChat.ToString+' '+Ord(aOn).ToString;
end;

function RouteCmdGroupSettingsJoin(aChat: Int64; aOn: Boolean): String;
begin
  Result:=RouteCmdGroupSettings(aChat, aOn)+' '+_dtJn;
end;

function RouteCmdJoinSpam(aChat, aUser: Int64): String;
begin
  Result:=_dJnSpm+' '+aChat.ToString+' '+aUser.ToString;
end;

{ The (chat,user) identity rides in the message slot: the reaction handlers
  tell the reaction case by the trailing reaction marker, exactly like the
  verdict routes do }
function RouteCmdReactionRollback(aChat, aUser: Int64; IsConfirmation: Boolean): String;
var
  aSym: String;
begin
  if IsConfirmation then
    aSym:=_dtRC
  else
    aSym:=_dtR;
  Result:=_dSpm+' '+aChat.ToString+' '+aUser.ToString+' '+aSym+' '+'r';
end;

function RouteCmdJoinRollback(aChat, aUser: Int64; IsConfirmation: Boolean): String;
var
  aSym: String;
begin
  if IsConfirmation then
    aSym:=_dtRC
  else
    aSym:=_dtR;
  Result:=RouteCmdJoinSpam(aChat, aUser)+' '+aSym;
end;

{ The content key rides in its own token. A chat origin carries none: its
  key derives from the identity, which the handler reads off the route
  anyway, and the 16 digits would push the widest route past the 64 bytes
  Telegram allows a callback }
function RouteKeyToken(aChat: Int64; aMsg: Integer; const aKey: String): String;
begin
  if ((aChat<>0) and (aMsg<>0)) or aKey.IsEmpty then
    Result:='-'
  else
    Result:=aKey;
end;

function ForwardChatKey(aChat: Int64; aMsg: Integer): String;
begin
  Result:='c'+aChat.ToString+'m'+aMsg.ToString;
end;

{ The hash wraps by design, so the check switches of the test runners must
  not turn the multiplication into an overflow error }
function ForwardContentHash(const aText, aMedia: String): String;
const
  { FNV-1a, 64 bit }
  _FNVOffset = UInt64(14695981039346656037);
  _FNVPrime = UInt64(1099511628211);
var
  aSource: String;
  aHash: UInt64;
  aByte: Byte;
  i: Integer;
begin
  if aText<>EmptyStr then
    aSource:='t'+Trim(aText)
  else
    aSource:='m'+aMedia;
  { Only the kind marker is left: no text and no media to key the content by }
  if Length(aSource)=1 then
    Exit(EmptyStr);
  {$push}{$R-}{$Q-}
  aHash:=_FNVOffset;
  for i:=1 to Length(aSource) do
  begin
    { ASCII letters fold to lower case; anything beyond is hashed as it is,
      so the key needs no wide string manager }
    aByte:=Byte(aSource[i]);
    if (aByte>=Ord('A')) and (aByte<=Ord('Z')) then
      Inc(aByte, 32);
    aHash:=aHash xor aByte;
    aHash:=aHash*_FNVPrime;
  end;
  {$pop}
  Result:=HexStr(aHash, 16);
end;

{ The Ord(Boolean) verdict keeps the route readable and the trailing text
  marker stays optional: a media forward trains nothing, so its handler must
  not mistake the identity line of the card for the content }
function RouteCmdForwardSpam(aChat, aMsg, aUser: Int64; IsSpam: Boolean; const aKey: String;
  aHasText: Boolean): String;
begin
  Result:=_dFSpm+' '+aChat.ToString+' '+aMsg.ToString+' '+aUser.ToString+' '+Ord(IsSpam).ToString+' '+
    RouteKeyToken(aChat, aMsg, aKey);
  if aHasText then
    Result+=' '+_dtTxt;
end;

{ The Undo entry repeats the identity and the key of the card it sits on:
  the handler overturns the verdict stored under that very key }
function RouteCmdForwardUndo(aChat, aMsg, aUser: Int64; IsConfirmation: Boolean; const aKey: String;
  aHasText: Boolean): String;
var
  aSym: String;
begin
  if IsConfirmation then
    aSym:=_dtRC
  else
    aSym:=_dtR;
  Result:=_dFSpm+' '+aChat.ToString+' '+aMsg.ToString+' '+aUser.ToString+' '+aSym+' '+
    RouteKeyToken(aChat, aMsg, aKey);
  if aHasText then
    Result+=' '+_dtTxt;
end;

function RouteMsgForwardClaim: String;
begin
  Result:='m'+' '+_dtFrwrdClm;
end;

function ForwardReportIdentity(aMessage: TTelegramMessageObj; out aChat, aUser: Int64;
  out aMsgID: Integer; out aKey: String; out aHasText: Boolean): Boolean;
var
  aMedia, aText: String;
begin
  aChat:=0;
  aMsgID:=0;
  aUser:=0;
  aKey:=EmptyStr;
  aMessage.ContentFromMessage(aText, aMedia);
  aHasText:=(aText<>EmptyStr);
  Result:=Assigned(aMessage.ForwardFromChat) or Assigned(aMessage.ForwardFrom);
  if not Result then
    Exit;
  { The chat origin names the source post, the user origin names the author:
    anonymous posts keep the chat but carry no author, ordinary group
    messages forwarded to the bot carry the author alone }
  if Assigned(aMessage.ForwardFromChat) then
  begin
    aChat:=aMessage.ForwardFromChat.ID;
    aMsgID:=aMessage.ForwardFromMessageID;
  end;
  if Assigned(aMessage.ForwardFrom) then
    aUser:=aMessage.ForwardFrom.ID;
  { Without a source post the content itself is the identity }
  if (aChat=0) or (aMsgID=0) then
    aKey:=ForwardContentHash(aText, aMedia);
end;

function ClipForwardText(const aText: String): String;
const
  _ClipLimit=4000;
var
  aB, aCut, aSeqLen: Integer;
begin
  Result:=aText;
  if Length(Result)<=_ClipLimit then
    Exit;
  aCut:=_ClipLimit;
  aB:=Ord(aText[aCut]);
  if (aB and $C0)=$80 then
  begin
    { A continuation byte at the cut: walk back to the lead of the sequence
      the cut runs through }
    while (aCut>1) and ((Ord(aText[aCut]) and $C0)=$80) do
      Dec(aCut);
    aB:=Ord(aText[aCut]);
  end;
  if aB>=$80 then
  begin
    { A lead byte at the cut means its sequence is the one split: keep the
      sequence whole only when it still fits under the limit, otherwise drop
      it and end on the previous boundary }
    if (aB and $E0)=$C0 then
      aSeqLen:=2
    else
      if (aB and $F0)=$E0 then
        aSeqLen:=3
      else
        if (aB and $F8)=$F0 then
          aSeqLen:=4
        else
          aSeqLen:=1;
    if aCut+aSeqLen-1<=_ClipLimit then
      aCut:=aCut+aSeqLen-1
    else
      Dec(aCut);
  end;
  Result:=Copy(aText, 1, aCut);
end;

function RouteCmdSettingsBack: String;
begin
  Result:=_dSetBack;
end;

function RouteCmdRightsHide(aChat: Int64): String;
begin
  { "rights hide <chat>": 27 bytes with the widest chat id, well under the
    64-byte callback limit }
  Result:=_dRghts+' '+_dtHide+' '+aChat.ToString;
end;

function RouteMsgUsrPrvcy: String;
begin
  Result:='m'+' '+_dtUsrPrvcy;
end;

function RouteMsgCmplnntIsBt(): String;
begin
  Result:='m'+' '+_dtCmplnntIsBt;
end;

function RouteMsgPrbblySpm(aSpamProbability, aHamProbability: Double; aIsEmojiMarker: Boolean): String;
begin
  Result:='m'+' '+_dtPrbblySpm+' '+aSpamProbability.ToString+' '+aHamProbability.ToString;
  if aIsEmojiMarker then
    Result+=' '+'emj';
end;

function BuildMsgUrl(aChat: TTelegramChatObj; aMsgID: Integer = 0): String;
const
  _ChatIDPrefix='-100';
var
  aTpl, aChatName, aMsgIDStr: String;
begin
  aChatName:=aChat.Username;
  if aChatName.IsEmpty then
  begin
    aChatName:=aChat.ID.ToString;
    if StartsStr(_ChatIDPrefix, aChatName) then
      aChatName:=RightStr(aChatName, Length(aChatName)-Length(_ChatIDPrefix))
    else
      Exit('https://t.me/'); { #todo : Maybe other handling? }
    aTpl:='https://t.me/c/%s/%s';
  end
  else
    aTpl:='https://t.me/%s/%s';
  if aMsgID<>0 then
    aMsgIDStr:=aMsgID.ToString
  else
    aMsgIDStr:=EmptyStr;
  Result:=Format(aTpl, [aChatName, aMsgIDStr]);
end;

{ The thresholds are inclusive, as /settings shows them: a member with the
  exact PatrolRate is already a Patrol }
function DefenderStatusOf(aRate, aPatrolRate, aGuardRate: Integer): TDefenderStatus;
begin
  if aRate>=aGuardRate then
    Result:=dsGuard
  else
    if aRate>=aPatrolRate then
      Result:=dsPatrol
    else
      Result:=dsStandard;
end;

function DefenderMark(aStatus: TDefenderStatus): String;
begin
  case aStatus of
    dsPatrol: Result:=_emjPatrol;
    dsGuard:  Result:=_emjSheriff;
  else
    Result:=EmptyStr;
  end;
end;

function DefenderStatusText(aStatus: TDefenderStatus): String;
begin
  case aStatus of
    dsPatrol: Result:=DefenderMark(aStatus)+' '+_sLvlPatrol;
    dsGuard:  Result:=DefenderMark(aStatus)+' '+_sLvlGrd;
  else
    Result:=_sLvlStndrd;
  end;
end;

function DefenderTag(aRate, aPatrolRate, aGuardRate: Integer): String;
var
  aStatus: TDefenderStatus;
begin
  aStatus:=DefenderStatusOf(aRate, aPatrolRate, aGuardRate);
  if aStatus>=dsPatrol then
    Result:=' '+DefenderMark(aStatus)+aRate.ToString
  else
    Result:=EmptyStr;
end;

function NextRankHint(aRate, aPatrolRate, aGuardRate: Integer): String;
begin
  case DefenderStatusOf(aRate, aPatrolRate, aGuardRate) of
    dsStandard: Result:=Format(_sNxtRnk, [DefenderStatusText(dsPatrol), aPatrolRate-aRate]);
    dsPatrol:   Result:=Format(_sNxtRnk, [DefenderStatusText(dsGuard), aGuardRate-aRate]);
  else
    Result:=EmptyStr;
  end;
end;

{ TCurrentEvent }

procedure TCurrentEvent.AddMessage(aIsReaction: Boolean);
var
  aInspectedUserName: String;
  aComplainant: Int64;
begin
  aInspectedUserName:=CaptionFromUser(InspectedUser);
  if Assigned(Complainant) then
    aComplainant:=Complainant.ID
  else
    aComplainant:=0;
  ORM.AddMessage(aInspectedUserName, InspectedUser.ID, InspectedChat.ID, aComplainant, InspectedMessageID, _msSpam,
    aIsReaction);
end;

procedure TCurrentEvent.AssignInspectedFromMsg(aMessage: TTelegramMessageObj);
var
  aMedia: String;
begin
  FContentType:=aMessage.ContentFromMessage(FInspectedMessage, aMedia);
  FIsExternalReply:=Assigned(aMessage.ExternalReply);
  if FIsExternalReply and Assigned(aMessage.Quote) then
      FInspectedMessage+=LineEnding+aMessage.Quote.Text;
  FInspectedChat:=aMessage.Chat;
  FInspectedUser:=aMessage.From;
  FInspectedMessageID:=aMessage.MessageId;
end;

procedure TCurrentEvent.AssignInspectedFromRctn(aReactionUpdated: TTelegramMessageReactionUpdated);
begin
  FInspectedChat:=aReactionUpdated.Chat;
  FInspectedUser:=aReactionUpdated.User;
  FInspectedMessageID:=aReactionUpdated.MessageID;
  FNewReactions:=aReactionUpdated.NewReactions;
end;

function TCurrentEvent.GetInspectedIsNewbie: Boolean;
begin
  if not FNewbieKnown then
  begin
    FInspectedIsNewbie:=Assigned(FInspectedUser) and Assigned(FInspectedChat) and
      ORM.IsNewbieInChat(FInspectedChat.ID, FInspectedUser.ID);
    FNewbieKnown:=True;
  end;
  Result:=FInspectedIsNewbie;
end;

function TCurrentEvent.BanOrNotToBan(aInspectedChat, aInspectedUser: Int64; const aInspectedUserName: String;
  aInspectedMessage: LongInt; aIsSpam: Boolean; aExecutor: Int64): TNotifyCauses;
var
  aMsg: String;
begin
  Result:=[];
  ORM.UpdateRatings(aInspectedChat, aInspectedMessage, aIsSpam);
  if aIsSpam then
  begin
    { The context line sits immediately before the calls: the library logs
      its errors without the chat, so this one ties the failure records to
      the verdict and the executor }
    Bot.Logger.Info(Format('Verdict spam: chat #%d, message #%d, user #%d by moderator #%d',
      [aInspectedChat, aInspectedMessage, aInspectedUser, aExecutor]));
    if not Bot.deleteMessage(aInspectedChat, aInspectedMessage) then
    begin
      { Telegram answers the missing permission and the expired message with
        the same text: the complaint row's creation time stands in for the
        message date the verdict context no longer carries }
      Include(Result, ClassifyActionFailure(baDelete, Bot.LastErrorDescription, ORM.Message.CreatedAt));
      LogActionFailure(Bot, baDelete, aInspectedChat, aInspectedUser, aInspectedMessage,
        ClassifyActionFailure(baDelete, Bot.LastErrorDescription, ORM.Message.CreatedAt));
    end;
    if not Bot.banChatMember(aInspectedChat, aInspectedUser) then
    begin
      Include(Result, ClassifyActionFailure(baBan, Bot.LastErrorDescription));
      LogActionFailure(Bot, baBan, aInspectedChat, aInspectedUser, aInspectedMessage,
        ClassifyActionFailure(baBan, Bot.LastErrorDescription));
    end;
    ORM.SaveUserSpamStatus(aInspectedUser, aInspectedUserName);
    aMsg:=_sInspctdMsgHsDlt;
  end
  else begin
    ORM.SaveUserSpamStatus(aInspectedUser, aInspectedUserName, False);
    aMsg:=_sInspctdMsgIsNtSpm;
  end;
  if Assigned(Bot.CurrentUser) then
    Bot.sendMessage(Bot.CurrentUser.ID, aMsg);
end;

constructor TCurrentEvent.Create(aBot: TTelegramSender; aBotORM: TBotORM);
begin
  FBot:=aBot;
  FBotORM:=aBotORM;
  FComplainantRate:=-1;
  inherited Create;
end;

function TCurrentEvent.ProcessComplaint(aCanBeSilentBan: Boolean; aSpamStatus: Integer): TNotifyCauses;
var
  aInspectedUserName: String;
  aIsFirstComplaint: Boolean;
  aComplainant: Int64;
begin
  Result:=[];
  aInspectedUserName:=CaptionFromUser(InspectedUser);
  if Assigned(Complainant) then
    aComplainant:=Complainant.ID
  else
    aComplainant:=0;
  ORM.GetNSaveMessage(aInspectedUserName, InspectedUser.ID, InspectedChat.ID, aComplainant, InspectedMessageID,
    aIsFirstComplaint, aSpamStatus);
  if aIsFirstComplaint then
    if not aCanBeSilentBan then
      SendMessagesToAdmins(aSpamStatus=_msSpam);
  if Assigned(Complainant) then
    ORM.AddComplaint(aComplainant, InspectedChat.ID, InspectedMessageID);
  if aSpamStatus=_msSpam then
    { The complainant rides into the context line as the executor: 0 names
      the bot's own decision }
    Result:=BanOrNotToBan(InspectedChat.ID, InspectedUser.ID, aInspectedUserName, InspectedMessageID, True,
      aComplainant);
end;

procedure TCurrentEvent.ProcessSpamReaction(aCanBeSilentBan: Boolean; aSpamStatus: Integer);
var
  aInspectedUserName: String;
  aIsFirstReaction: Boolean;
  aComplainant: Int64;
begin
  aInspectedUserName:=CaptionFromUser(InspectedUser);
  if Assigned(Complainant) then
    aComplainant:=Complainant.ID
  else
    aComplainant:=0;
  ORM.GetNSaveReaction(aInspectedUserName, InspectedUser.ID, InspectedChat.ID, aComplainant, InspectedMessageID,
    aIsFirstReaction, aSpamStatus);
  if aIsFirstReaction then
    if not aCanBeSilentBan then
      SendMessagesToAdmins(aSpamStatus=_msSpam, False, True);
  if Assigned(Complainant) then
    ORM.AddComplaint(aComplainant, InspectedChat.ID, InspectedMessageID);
  if aSpamStatus=_msSpam then
    BanReactionSpam(InspectedChat.ID, InspectedUser.ID, aInspectedUserName, True);
end;

function TCurrentEvent.IsGroup: Boolean;
begin
  Result:=Assigned(FInspectedUser) and (FInspectedUser.ID<>FInspectedChat.ID)
end;

procedure TCurrentEvent.ClassifyMessage(aSpamFilter: TSpamFilter);
var
  aSpamStatus: Integer;
  aAdditionalFactor: Double;
begin
  FEmojiMarker:=False;
  if CountEmojis(InspectedMessage)<Conf.SpamFilter.EmojiLimit then
  begin
    aSpamFilter.Classify(InspectedMessage, FHamProbability, FSpamProbability);
    case FContentType of
      { Reducing the spam factor threshold for auto ban }
      cntPhoto, cntVideo, cntAudio, cntVoice: aAdditionalFactor:=Conf.SpamFilter.MediaRatio;
    else
      aAdditionalFactor:=1
    end;
    if FIsExternalReply then
      aAdditionalFactor*=0.2;
    if SpamFactor>Conf.SpamFilter.DefinitelySpam*aAdditionalFactor then
      aSpamStatus:=_msSpam
    else
      if SpamFactor<Conf.SpamFilter.DefinitelyHam then
        { Definitely ham: nothing to store and no reason to bother administrators }
        Exit
      else
        aSpamStatus:=_msUnknown;
  end
  else begin
    FHamProbability:=0;
    FSpamProbability:=0;
    FEmojiMarker:=True;
    aSpamStatus:=_msSpam;
  end;
  ProcessComplaint(False, aSpamStatus);
end;

procedure TCurrentEvent.TrainFromMessage(aSpamFilter: TSpamFilter; aIsSpam: Boolean);
begin
  aSpamFilter.Train(InspectedMessage, aIsSpam);
end;

function TCurrentEvent.SpamFactor: Double;
begin
  Result:=FSpamProbability-FHamProbability;
end;

function TCurrentEvent.BanReactionSpam(aInspectedChat, aInspectedUser: Int64; const aInspectedUserName: String;
  aIsSpam: Boolean; aExecutor: Int64): TNotifyCauses;
var
  aMsg: String;
begin
  Result:=[];
  if aIsSpam then
  begin
    { The context line precedes the ban: the library's failure records carry
      no chat, and the reacted-to message identifies the card }
    Bot.Logger.Info(Format('Verdict spam: chat #%d, message #%d, reaction of user #%d by moderator #%d',
      [aInspectedChat, ORM.Reaction.Message, aInspectedUser, aExecutor]));
    if not Bot.banChatMember(aInspectedChat, aInspectedUser) then
    begin
      Include(Result, ClassifyActionFailure(baBan, Bot.LastErrorDescription));
      LogActionFailure(Bot, baBan, aInspectedChat, aInspectedUser, ORM.Reaction.Message,
        ClassifyActionFailure(baBan, Bot.LastErrorDescription));
    end;
    ORM.SaveUserSpamStatus(aInspectedUser, aInspectedUserName);
    aMsg:=_sSpmRctnBnd;
  end
  else begin
    ORM.SaveUserSpamStatus(aInspectedUser, aInspectedUserName, False);
    Bot.unbanChatMember(aInspectedChat, aInspectedUser, True);
    aMsg:=_sSpmRctnIsNtSpm;
  end;
  if Assigned(Bot.CurrentUser) then
    Bot.sendMessage(Bot.CurrentUser.ID, aMsg);
end;

procedure TCurrentEvent.SendMessagesToAdmins(aIsDefinitlySpam: Boolean; aIsPreventively: Boolean; aIsReaction: Boolean);
var
  aChatMembers: TopfChatMembers.TEntities;
  aFailed: TInt64List;
  aIsUserPrivacy: Boolean;
  aChatMember: TChatMember;
  aUserID: Int64;
begin
  aChatMembers:=TopfChatMembers.TEntities.Create;
  aFailed:=TInt64List.Create;
  try
    ORM.GetModeratorsByChat(FInspectedChat.ID, aChatMembers);
    aIsUserPrivacy:=False;
    for aChatMember in aChatMembers do
      if aChatMember.Moderator then
      begin
        { Skip moderators marked unreachable by a previous attempt and those
          who opted out in /settings }
        if (not aChatMember.NotifyOk) or (not aChatMember.NotifyOn) then
          Continue;
        SendToModerator(aChatMember.User, aIsDefinitlySpam, aIsPreventively, aIsUserPrivacy, aIsReaction);
        if MessageUnreachable(Bot) then
          aFailed.Add(aChatMember.User);
      end;
    { Mark only after the iteration: reusing the ORM entity mid-iteration
      invalidates the list being walked (access violation) }
    for aUserID in aFailed do
    begin
      ORM.MarkModeratorUndeliverable(FInspectedChat.ID, aUserID);
      Bot.Logger.Error(Format('Moderator #%d does not receive notifications (chat not opened or bot blocked); skipped until the next /update', [aUserID]));
    end;
  finally
    aFailed.Free;
    aChatMembers.Free;
  end;
end;

{ The chat and the joined user are the inspected ones assigned by the caller.
  The Spam button lets a moderator ban the newcomer before he posts anything;
  a failed delivery marks the moderator unreachable exactly like the
  moderation notifications do }
procedure TCurrentEvent.NotifyNewMember;
var
  aBtn: TInlineKeyboardButton;
  aChatMembers: TopfChatMembers.TEntities;
  aChatName, aURL, aUserCaption: String;
  aFailed: TInt64List;
  aKB: TInlineKeyboard;
  aLine: TInlineKeyboardButtons;
  aReplyMarkup: TReplyMarkup;
  aChatMember: TChatMember;
  aUserID: Int64;
begin
  aChatMembers:=TopfChatMembers.TEntities.Create;
  aFailed:=TInt64List.Create;
  try
    { The chat object of the update carries the title even where getChat
      would fail, so the jump link is built from it directly }
    aChatName:=InspectedChat.Title;
    if aChatName.IsEmpty then
      aChatName:='@'+InspectedChat.Username;
    aURL:=BuildMsgUrl(InspectedChat);
    aUserCaption:=CaptionFromUser(InspectedUser);
    ORM.GetModeratorsByChat(InspectedChat.ID, aChatMembers);
    for aChatMember in aChatMembers do
      if aChatMember.Moderator and aChatMember.NotifyOk and aChatMember.JoinNotify then
      begin
        aReplyMarkup:=TReplyMarkup.Create;
        try
          aKB:=aReplyMarkup.CreateInlineKeyBoard;
          aKB.Add.AddButtonUrl(Format(_sBtnPair, [_sNwMmbr, aUserCaption]),
            Format(_dTgUsrUrl, [InspectedUser.ID]));
          aLine:=aKB.Add;
          aBtn:=TInlineKeyboardButton.Create('Spam');
          aBtn.Style:='danger';
          aBtn.callback_data:=RouteCmdJoinSpam(InspectedChat.ID, InspectedUser.ID);
          aLine.Add(aBtn);
          aKB.Add.AddButtonUrl(_emjMonocle+' '+aChatName, aURL);
          Bot.sendMessage(aChatMember.User, Format(_sNwMmbrJnd,
            [InspectedUser.ID, aUserCaption, aChatName, aURL]), pmMarkdown, False, aReplyMarkup);
        finally
          aReplyMarkup.Free;
        end;
        if MessageUnreachable(Bot) then
          aFailed.Add(aChatMember.User);
      end;
    { Mark only after the iteration: reusing the ORM entity mid-iteration
      invalidates the list being walked (access violation) }
    for aUserID in aFailed do
    begin
      ORM.MarkModeratorUndeliverable(InspectedChat.ID, aUserID);
      Bot.Logger.Error(Format('Moderator #%d does not receive notifications (chat not opened or bot blocked); skipped until the next /update', [aUserID]));
    end;
  finally
    aFailed.Free;
    aChatMembers.Free;
  end;
end;

{ aModerator - The one to whom the message is being sent from the bot
  aIsDefinitelySpam - True is considered to be a spammer.
    If not the moderator will be offered the choice to click: is the spammer being inspected or not?
  aIsPreventively - Means that the user was preemptively banned based on the available information.
  aIsUserPrivacy - If installed, then someone (the inspected person or the complainant) has strict privacy tg settings.
  }
procedure TCurrentEvent.SendToModerator(aModerator: Int64; aIsDefinitelySpam, aIsPreventively: Boolean;
  var aIsUserPrivacy: Boolean; aIsReaction: Boolean);
var
  aReplyMarkup: TReplyMarkup;
  aKB: TInlineKeyboard;
  aInspctdUsr, aCmplnnt, s: String;

  procedure AddVerdictBtnPair(const aSpmCmd, aHmCmd: String);
  var
    aBtn: TInlineKeyboardButton;
    aLine: TInlineKeyboardButtons;
  begin
    aLine:=aKB.Add;
    aBtn:=TInlineKeyboardButton.Create('Spam');
    aBtn.Style:='danger';
    aBtn.callback_data:=aSpmCmd;
    aLine.Add(aBtn);
    aBtn:=TInlineKeyboardButton.Create('Not Spam');
    aBtn.Style:='success';
    aBtn.callback_data:=aHmCmd;
    aLine.Add(aBtn);
  end;

  function InspctdCaption(const aLabel: String): String;
  begin
    if InspectedIsNewbie then
      Result:=_emjNewbie+' '+aLabel
    else
      Result:=aLabel;
  end;

begin
  aReplyMarkup:=TReplyMarkup.Create;
  try
    aKB:=aReplyMarkup.CreateInlineKeyBoard;
    if aIsDefinitelySpam then
    begin
      aInspctdUsr:= Format(_sBtnPair, [InspctdCaption(_sBndUsr), CaptionFromUser(InspectedUser)]);
      if Assigned(Complainant) then
        aCmplnnt:=Format(_sBtnPair, [_sCmplnnt, CaptionFromUser(Complainant)])+
          DefenderTag(FComplainantRate, Conf.PatrolRate, Conf.GuardRate)
      else
        aCmplnnt:=_sBtnBtCmplnnt;
      if aIsUserPrivacy  then
      begin
        aKB.Add.AddButton(aInspctdUsr, RouteMsgUsrPrvcy);
        if Assigned(Complainant) then
          aKB.Add.AddButton(aCmplnnt,  RouteMsgUsrPrvcy)
        else
          aKB.Add.AddButton(aCmplnnt, RouteMsgCmplnntIsBt);
      end
      else begin
        aKB.Add.AddButtonUrl(aInspctdUsr,  Format(_dTgUsrUrl, [FInspectedUser.ID]));
        if Assigned(Complainant) then
          aKB.Add.AddButtonUrl(aCmplnnt, Format(_dTgUsrUrl, [FComplainant.ID]))
        else
          aKB.Add.AddButton(aCmplnnt, RouteMsgCmplnntIsBt);
      end;
      { The Undo entry follows the identity the ban was keyed by: the
        reaction verdicts are stored per (chat,user), not per message, and
        the preventive join ban of a known spammer leaves no message row at
        all - its rollback rides the jspam route }
      if aIsReaction then
        aKB.Add.AddButton(_sIsErnsBn,
          RouteCmdReactionRollback(InspectedChat.ID, InspectedUser.ID, True))
      else
        if not aIsPreventively then
          aKB.Add.AddButton(_sIsErnsBn,
            RouteCmdSpamLastChecking(InspectedChat.ID, InspectedMessageID, True))
        else
          if InspectedMessageID=0 then
            aKB.Add.AddButton(_sIsErnsBn,
              RouteCmdJoinRollback(InspectedChat.ID, InspectedUser.ID, True))
    end
    else begin
      if aIsReaction then
        AddVerdictBtnPair(RouteCmdReaction(InspectedChat.ID, InspectedUser.ID, True),
          RouteCmdReaction(InspectedChat.ID, InspectedUser.ID, False))
      else
        AddVerdictBtnPair(RouteCmdSpam(InspectedChat.ID, InspectedMessageID, True),
          RouteCmdSpam(InspectedChat.ID, InspectedMessageID, False));
      aKB.Add.AddButtonUrl(_sInspctdMsg, BuildMsgUrl(InspectedChat, InspectedMessageID));
      aInspctdUsr:=Format(_sBtnPair, [InspctdCaption(_sInspctdUsr), CaptionFromUser(InspectedUser)]);
      if aIsUserPrivacy then
        aKB.Add.AddButton(aInspctdUsr, RouteMsgUsrPrvcy)
      else
        aKB.Add.AddButtonUrl(aInspctdUsr,  Format(_dTgUsrUrl, [InspectedUser.ID]));
      if not Assigned(Complainant) then
        aKB.Add.AddButton(_sBtnBtCmplnnt, RouteMsgCmplnntIsBt);
    end;
    if Assigned(InspectedChat) then
      aKB.Add.AddButtonUrl(_emjMonocle+' '+InspectedChat.Username, BuildMsgUrl(InspectedChat));
    if not (aIsReaction or Assigned(Complainant) or aIsPreventively) then
    begin
      s:=_emjInfrmtn+' ';
      if (SpamFactor>0) or EmojiMarker then
        s+= _sMybItsSpm
      else
        s+=_sMybItsNtSpm;
      aKB.Add.AddButton(s, RouteMsgPrbblySpm(SpamProbability, HamProbability, EmojiMarker));
    end;
    if aIsReaction then
    begin
      if aIsDefinitelySpam then
        Bot.sendMessage(aModerator, Format(_sSpmRctn+LineEnding+_sPrvntvlyBnd,
          [InspectedUser.ID, CaptionFromUser(InspectedUser)]), pmMarkdown, aIsDefinitelySpam, aReplyMarkup)
      else
        Bot.sendMessage(aModerator, Format(_sIsThsRctnSpm, [NewReactions.CommaString]), pmDefault, False,
          aReplyMarkup);
    end
    else begin
      if aIsPreventively then
        Bot.sendMessage(aModerator, Format(_sPrvntvlyBnd, [InspectedUser.ID, CaptionFromUser(InspectedUser)]),
          pmMarkdown, aIsDefinitelySpam, aReplyMarkup)
      else
          Bot.copyMessage(aModerator, InspectedChat.ID, InspectedMessageID, aIsDefinitelySpam, aReplyMarkup);
    end;
  finally
    aReplyMarkup.Free;
  end;
  if not aIsUserPrivacy then
  begin
    aIsUserPrivacy:=(Bot.LastErrorCode=400) and ContainsStr(Bot.LastErrorDescription, _tgErrBtnUsrPrvcyRstrctd);
    if aIsUserPrivacy then
      SendToModerator(aModerator, aIsDefinitelySpam, aIsPreventively, aIsUserPrivacy, aIsReaction);
  end;
end;

initialization
  _sBtnBtCmplnnt:=Format(_emjbot+' '+_sBtnPair, [_sCmplnnt, 'the bot']);

end.

