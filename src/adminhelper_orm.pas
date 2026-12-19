unit adminhelper_orm;

{$mode ObjFPC}{$H+}

interface

uses
  dSQLdbBroker, dOpf, SysUtils, classes, fgl, brk_tg_config, adminhelper_conf
  ;

type
  THelperObjctRoot = class(TObject)
  public
    procedure Clear; virtual; abstract;
  end;

  { TBotUser }

  TBotUser = class(THelperObjctRoot)
  private
    FAppearance: Int64;
    FName: String;
    FRate: Integer;
    FId: Int64;
    FSpammer: Integer;
    function GetAppearanceAsDateTime: TDateTime;
    procedure SetAppearanceAsDateTime(AValue: TDateTime);
  public
    procedure Clear; override;
    property AppearanceAsDateTime: TDateTime read GetAppearanceAsDateTime write SetAppearanceAsDateTime;
  published
    property ID: Int64 read FId write FId;
    property Name: String read FName write FName;
    property Rate: Integer read FRate write FRate;
    property Spammer: Integer read FSpammer write FSpammer;
    property Appearance: Int64 read FAppearance write FAppearance;
  end;

  { TChatMember }

  TChatMember = class(THelperObjctRoot)
  private
    FChat: Int64;
    FJoinNotify: Boolean;
    FModerator: Boolean;
    FNotifyOk: Boolean;
    FNotifyOn: Boolean;
    FUser: Int64;
  public
    { Delivered-by-default: a freshly created row must not mark its moderator
      undeliverable before the first read }
    constructor Create; reintroduce;
    procedure Clear; override;
  published
    property Chat: Int64 read FChat write FChat;
    property User: Int64 read FUser write FUser;
    property Moderator: Boolean read FModerator write FModerator;
    { False once a notification to this member failed with "chat not found"
      or the bot blocked; reset on the next /update }
    property NotifyOk: Boolean read FNotifyOk write FNotifyOk;
    { The moderator's own opt-in from /settings: survives /update, unlike
      NotifyOk. A notification is sent only when both are True }
    property NotifyOn: Boolean read FNotifyOn write FNotifyOn;
    { The per-group opt-in for the "new member joined" notifications: off for
      a fresh row, survives /update like NotifyOn; delivery still follows
      NotifyOk }
    property JoinNotify: Boolean read FJoinNotify write FJoinNotify;
  end;

  { TMembership }
  { The per-chat membership: appearance stores when the user was first seen
    joining this particular chat }

  TMembership = class(THelperObjctRoot)
  private
    FAppearance: Int64;
    FChat: Int64;
    FUser: Int64;
  public
    procedure Clear; override;
  published
    property Chat: Int64 read FChat write FChat;
    property User: Int64 read FUser write FUser;
    property Appearance: Int64 read FAppearance write FAppearance;
  end;

  { TTelegramMessageRoot }

  TTelegramMessageRoot = class(THelperObjctRoot)
  private
    FChat: Int64;
    FCreatedAt: Int64;
    FExecutor: Int64;
    FUser: Int64;
    FIsSpam: Integer;
    FMessage: Integer;
    FUserName: String;
  public
    procedure Clear; override;
  published
    property Chat: Int64 read FChat write FChat;
    property Message: Integer read FMessage write FMessage;
    property User: Int64 read FUser write FUser;
    property IsSpam: Integer read FIsSpam write FIsSpam;
    property Executor: Int64 read FExecutor write FExecutor;
    property UserName: String read FUserName write FUserName;
    property CreatedAt: Int64 read FCreatedAt write FCreatedAt;
  end;

  { TTelegramMessage }

  TTelegramMessage = class(TTelegramMessageRoot)
  public
    procedure Clear; override;
  end;

  { TTelegramReaction }

  TTelegramReaction = class(TTelegramMessageRoot)
  public
    procedure Clear; override;
  end;

  { TComplaint }

  TComplaint = class(THelperObjctRoot)
  private
    FChat: Int64;
    FComplainant: Int64;
    FCreatedAt: Int64;
    FID: Integer;
    FMessage: Integer;
  public
    procedure Clear; override;
  published
    property ID: Integer read FID write FID;
    property Chat: Int64 read FChat write FChat;
    property Message: Integer read FMessage write FMessage;
    property Complainant: Int64 read FComplainant write FComplainant;
    property CreatedAt: Int64 read FCreatedAt write FCreatedAt;
  end;

  { TClaim }
  { A report on a forwarded message filed by a user carrying no verdict
    right. It trains nothing and waits for the verdict on the same content
    key, which then confirms or refutes it }

  TClaim = class(THelperObjctRoot)
  private
    FAuthor: Int64;
    FChat: Int64;
    FClaimant: Int64;
    FCKey: String;
    FCreatedAt: Int64;
    FIsSpam: Integer;
    FMessage: Integer;
    FStatus: Integer;
  public
    procedure Clear; override;
  published
    { The content key: ForwardChatKey of the source post or ForwardContentHash
      of the content itself }
    property CKey: String read FCKey write FCKey;
    property Claimant: Int64 read FClaimant write FClaimant;
    property Author: Int64 read FAuthor write FAuthor;
    property Chat: Int64 read FChat write FChat;
    property Message: Integer read FMessage write FMessage;
    { The direction of the report: _msSpam claims spam, _msNotSpam claims ham }
    property IsSpam: Integer read FIsSpam write FIsSpam;
    { One of the _cs constants }
    property Status: Integer read FStatus write FStatus;
    property CreatedAt: Int64 read FCreatedAt write FCreatedAt;
  end;

  { TVerdict }
  { The verdict passed on a content key by a user carrying the verdict
    right. Its existence is what stops the filter from training on the same
    content twice and the claims from being settled twice }

  TVerdict = class(THelperObjctRoot)
  private
    FCKey: String;
    FCreatedAt: Int64;
    FExecutor: Int64;
    FIsSpam: Integer;
    FOverturned: Boolean;
  public
    procedure Clear; override;
  published
    property CKey: String read FCKey write FCKey;
    { The verdict in force: _msSpam or _msNotSpam }
    property IsSpam: Integer read FIsSpam write FIsSpam;
    property Executor: Int64 read FExecutor write FExecutor;
    { True once the opposite verdict replaced the first one: a content is
      reviewed once, afterwards its verdict is final }
    property Overturned: Boolean read FOverturned write FOverturned;
    property CreatedAt: Int64 read FCreatedAt write FCreatedAt;
  end;

  TopfBotUsers = specialize TdGSQLdbEntityOpf<TBotUser>;
  TopfMessages = specialize TdGSQLdbEntityOpf<TTelegramMessage>;
  TopfReactions = specialize TdGSQLdbEntityOpf<TTelegramReaction>;
  TopfComplaints = specialize TdGSQLdbEntityOpf<TComplaint>;
  TopfChatMembers = specialize TdGSQLdbEntityOpf<TChatMember>;
  TopfMemberships = specialize TdGSQLdbEntityOpf<TMembership>;
  TopfClaims = specialize TdGSQLdbEntityOpf<TClaim>;
  TopfVerdicts = specialize TdGSQLdbEntityOpf<TVerdict>;

  TInt64List = specialize TFPGList<Int64>;
  TIntList = specialize TFPGList<Integer>;

  { What became of a verdict passed on a content key }
  TVerdictOutcome = (
    { The first verdict on the content: the claims are settled by it }
    voNew,
    { The opposite verdict replaced the first one: the settlements reverse }
    voOverturn,
    { The verdict is already in force: nothing is trained or settled again }
    voDuplicate,
    { The content has been reviewed once already: the verdict is final }
    voFinal
  );

  { What became of a report filed without the verdict right }
  TClaimOutcome = (
    { Stored and waiting for a verdict }
    scPending,
    { A verdict was already in force: the report is confirmed or refuted }
    scSettled,
    { The same report is stored already, or its settlement never reopens }
    scUnchanged
  );

  { TBotORM }

  TBotORM = class
  private
    FCon: TdSQLdbConnector;
    FDBConfig: TDBConf;
    FLogFileName: String;
    FopChatMembers: TopfChatMembers;
    FopClaims: TopfClaims;
    FopComplaints: TopfComplaints;
    FopMemberships: TopfMemberships;
    FopMessages: TopfMessages;
    FopReactions: TopfReactions;
    FopUsers: TopfBotUsers;
    FopVerdicts: TopfVerdicts;
    { dOPF 4.0 strict transactions: every write runs as one explicit unit of
      work through RunWrite (RunInTransaction: commit on success, rollback
      and re-raise on failure, a transient disconnect reconnects and retries
      the whole unit once). The parameterless inner methods carry their
      arguments through these fields, the way the shared entities carry
      row state }
    FEntityInsertMode: Boolean;  { Add (True) or Modify for the save twins }
    FBatchChat: Int64;           { AddChatMembers arguments }
    FBatchModerator: Boolean;
    FBatchUsers: TInt64List;
    FClearList: TopfChatMembers.TEntities;  { ClearModeratorsForChat }
    FStaleChats: TInt64List;     { ResetNotifyErrors }
    FResetUser: Int64;
    FVerdictIsInsert: Boolean;   { ApplyVerdict arguments }
    FSettleKey: String;          { SettleClaims arguments }
    FSettleIsSpam: Boolean;
    FSettleOverturn: Boolean;
    procedure AddChatMember(aChat, aUser: Int64; aModerator: Boolean); // Without Apply table
    function Con: TdSQLdbConnector;
    class procedure CreateDB({%H-}aConnection: TdSQLdbConnector);
    function GetClaim: TClaim;
    function GetMessage: TTelegramMessage;
    function GetopChatMembers: TopfChatMembers;
    function GetopClaims: TopfClaims;
    function GetopComplaints: TopfComplaints;
    function GetopMemberships: TopfMemberships;
    function GetopMessages: TopfMessages;
    function GetopReactions: TopfReactions;
    function GetopUsers: TopfBotUsers;
    function GetopVerdicts: TopfVerdicts;
    function GetReaction: TTelegramReaction;
    function GetUser: TBotUser;
    function GetVerdict: TVerdict;
    { Settles the claims stored under a content key by the verdict passed on
      it and moves the claimants' ratings accordingly; aOverturn reverses the
      settlements the first verdict made before it settles what is pending }
    procedure SettleClaims(const aKey: String; aVerdictIsSpam, aOverturn: Boolean);
    procedure RunWrite(aProc: TdTransactionProc);
    procedure DoAddChatMembers;
    procedure DoAddComplaint;
    procedure DoClearModerators;
    procedure DoSaveMessage;
    procedure DoSaveReaction;
    procedure DoSaveUser;
    procedure DoModifyChatMember;
    procedure DoResetNotifyErrors;
    procedure DoAddMembership;
    procedure DoSaveClaim;
    procedure DoApplyVerdictAndSettle;
    procedure DoSettleClaims;
  protected
    property opMessages: TopfMessages read GetopMessages;
    property opReactions: TopfReactions read GetopReactions;
    property opComplaints: TopfComplaints read GetopComplaints;
    property opChatMembers: TopfChatMembers read GetopChatMembers;
    property opMemberships: TopfMemberships read GetopMemberships;
    property opUsers: TopfBotUsers read GetopUsers;
    property opClaims: TopfClaims read GetopClaims;
    property opVerdicts: TopfVerdicts read GetopVerdicts;
  public
    procedure AddChatMembers(aChat: Int64; aModerator: Boolean; aUsers: TInt64List);
    procedure AddComplaint(aComplainant, aInspectedChat: Int64; aInspectedMessage: Integer);
    procedure ClearModeratorsForChat(aChat: Int64);
    constructor Create(aDBConf: TDBConf);
    destructor Destroy; override;
    function GetMessage(aInspectedChat: Int64; aInspectedMessage: Integer): Boolean;
    procedure GetModeratorsByChat(aChat: Int64; aModerators: TopfChatMembers.TEntities);
    { The distinct chats any moderator row names: the /check table walks
      them }
    procedure GetModeratedChatList(aChats: TInt64List);
    procedure GetUndeliverableModerators(aChat: Int64; aUsers: TInt64List);
    procedure MarkModeratorUndeliverable(aChat, aUser: Int64);
    { All chats where the user is a moderator, with the notification flags }
    procedure GetModeratedChats(aUser: Int64; aChats: TopfChatMembers.TEntities);
    { The /settings flag: turning on also clears NotifyOk, the user is
      obviously reachable while talking to the bot }
    procedure SetUserNotify(aChat, aUser: Int64; aOn: Boolean);
    { The per-group new-members opt-in: the same delivery reset as
      SetUserNotify, off for a freshly created row }
    procedure SetUserJoinNotify(aChat, aUser: Int64; aOn: Boolean);
    { Clears stale NotifyOk=False marks: the user has just contacted the bot }
    procedure ResetNotifyErrors(aUser: Int64);
    function GetReaction(aInspectedChat, aInspectedUser: Int64): Boolean;
    function IsNewbieInChat(aChat, aUserID: Int64): Boolean;
    procedure SaveMembershipAppearance(aChat, aUser: Int64);
    procedure GetNSaveMessage(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
      aInspectedMessage: Integer; out aIsFirstComplaint: Boolean; aSpamStatus: Integer = 0);
    procedure GetNSaveReaction(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
      aInspectedMessage: Integer; out aIsFirstReaction: Boolean; aSpamStatus: Integer = 0);
    procedure AddMessage(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
      aInspectedMessage: Integer; aSpamStatus: Integer; aIsReaction: Boolean = False);
    procedure ModifyMessage(aIsSpam: Boolean; aExecutor: Int64);
    { Flips the loaded reaction row's verdict, keeping the executor: the
      rollback of a reaction ban must preserve who executed the original
      action, exactly like ModifyMessage does on a rollback }
    procedure ModifyReaction(aIsSpam: Boolean);
    function GetUserByID(aUserID: Int64): Boolean;
    function IsModerator(aChat, aUser: Int64): Boolean;
    { True when the user moderates a chat the member was seen joining: the
      tie between a moderator and a forwarded message whose source chat
      Telegram did not name }
    function IsModeratorOfMember(aUser, aMember: Int64): Boolean;
    { Loads the claim a claimant filed under a content key; False when there
      is none }
    function GetClaim(const aKey: String; aClaimant: Int64): Boolean;
    { Stores a report filed without the verdict right under the content key;
      a pending report follows the latest press, a settled one never reopens.
      A verdict already in force on the content settles the report at once }
    function SaveClaim(const aKey: String; aClaimant, aAuthor, aChat: Int64; aMessage: Integer;
      aIsSpam: Boolean): TClaimOutcome;
    { Loads the verdict in force on a content key; False when there is none }
    function FindVerdict(const aKey: String): Boolean;
    { Registers a verdict passed on a content key and settles the claims
      stored under it: the first verdict settles what is pending, the
      opposite verdict reverses that settlement once and settles the rest,
      anything after is final }
    function ApplyVerdict(const aKey: String; aIsSpam: Boolean; aExecutor: Int64): TVerdictOutcome;
    function ModifyMessageIfNotChecked(aIsSpam: Boolean; aExecutor: Int64 = 0): Boolean;
    procedure UpdateRatings(aChatID: Int64; aMsgID: LongInt; aIsSpam: Boolean; aIsRollback: Boolean = False;
      aExecutor: Int64 = 0);
    procedure SaveUserAppearance(aIsNew: Boolean);
    procedure SaveUserSpamStatus(aUserID: Int64; const aUserName: String; aIsSpammer: Boolean = True);
    procedure SaveUser(aIsNew: Boolean);
    function UserByID(aUserID: Int64): TBotUser;
    { Drops and reopens the shared DB connection after CheckDisconnectErr }
    procedure Reconnect;
    property DBConfig: TDBConf read FDBConfig write FDBConfig;
    property LogFileName: String read FLogFileName write FLogFileName;
    property Message: TTelegramMessage read GetMessage;
    property Reaction: TTelegramReaction read GetReaction;
    property User: TBotUser read GetUser;
    { The claim and the verdict the claim and verdict methods leave loaded }
    property Claim: TClaim read GetClaim;
    property Verdict: TVerdict read GetVerdict;
  end;

const
    _msUnknown = 0;
    _msSpam    = 1;
    _msNotSpam = -1;

    _Penalty = 6;

    { Claim statuses: pending waits for a verdict, confirmed and refuted are
      its outcomes, withdrawn is a confirmation taken back by an overturned
      verdict }
    _csPending   = 0;
    _csConfirmed = 1;
    _csRefuted   = -1;
    _csWithdrawn = 2;

{ True for transient connection failures: reconnecting and retrying the query
  helps; anything else (bad SQL, schema mismatch) must propagate }
function CheckDisconnectErr(const aErrMessage: string): Boolean;
{ True when the insert lost a race against a concurrent webhook delivery }
function CheckDuplicateKeyErr(const aErrMessage: string): Boolean;

implementation

uses
  DateUtils, SQLDB, mysql80dyn, global, dSqlBuilder
  ;

var
  { Serializes every connection setup process-wide: the MySQL client library
    documents mysql_library_init as not thread-safe, and two concurrent
    connects poison its globals - the daemon then faults inside libmysql
    anywhere and at any later time until restarted. Observed exactly this:
    two requests faulting inside mysql_real_connect 30 ms apart after a
    burst of updates queued during downtime }
  _DBConnectLock: TRTLCriticalSection;

function CheckDisconnectErr(const aErrMessage: string): Boolean;
const
  _sqlE_ClntWsDcnctd='The client was disconnected by the server because of inactivity';
  _sqlE_LstCntn='Lost connection to MySQL server during query';
begin
  Result:=aErrMessage.Contains(_sqlE_ClntWsDcnctd) or aErrMessage.Contains(_sqlE_LstCntn);
end;

{ Two webhook deliveries racing between the "is it stored?" check and the
  INSERT hit the same primary key (e.g. two reactions of one spammer);
  the loser turns its insert into an update }
function CheckDuplicateKeyErr(const aErrMessage: string): Boolean;
const
  _sqlE_DupEntry='Duplicate entry';
begin
  Result:=aErrMessage.Contains(_sqlE_DupEntry);
end;

{ TBotUser }

procedure TBotUser.SetAppearanceAsDateTime(AValue: TDateTime);
begin
  FAppearance:=DateTimeToUnix(AValue, False);
end;

function TBotUser.GetAppearanceAsDateTime: TDateTime;
begin
  Result:=UnixToDateTime(FAppearance, False);
end;

procedure TBotUser.Clear;
begin
  FName:=EmptyStr;
  FRate:=0;
  FAppearance:=0;
  FSpammer:=_msUnknown;
end;

{ TChatMember }

constructor TChatMember.Create;
begin
  inherited Create;
  Clear;
end;

procedure TChatMember.Clear;
begin
  FChat:=0;
  FUser:=0;
  FModerator:=False;
  FNotifyOk:=True;
  FNotifyOn:=True;
  FJoinNotify:=False;
end;

{ TMembership }

procedure TMembership.Clear;
begin
  FChat:=0;
  FUser:=0;
  FAppearance:=0;
end;

{ TTelegramMessageRoot }

procedure TTelegramMessageRoot.Clear;
begin
  FIsSpam:=0;
  FExecutor:=0;
  FUserName:=EmptyStr;
  FCreatedAt:=0;
end;

{ TTelegramMessage }

procedure TTelegramMessage.Clear;
begin  
  inherited Clear;
  FUser:=0;
end;

{ TTelegramReaction }

procedure TTelegramReaction.Clear;
begin
  inherited Clear;
  FMessage:=0;
end;

{ TComplaint }

procedure TComplaint.Clear;
begin
  FChat:=0;
  FComplainant:=0;
  FMessage:=0;
  FCreatedAt:=0;
end;

{ TClaim }

{ The key fields stay: a failed lookup leaves them for the insert that
  usually follows, the way SaveMembershipAppearance relies on }
procedure TClaim.Clear;
begin
  FAuthor:=0;
  FChat:=0;
  FMessage:=0;
  FIsSpam:=_msUnknown;
  FStatus:=_csPending;
  FCreatedAt:=0;
end;

{ TVerdict }

procedure TVerdict.Clear;
begin
  FIsSpam:=_msUnknown;
  FExecutor:=0;
  FOverturned:=False;
  FCreatedAt:=0;
end;

{ TBotORM }

function TBotORM.GetopClaims: TopfClaims;
begin
  if not Assigned(FopClaims) then
  begin
    FopClaims:=TopfClaims.Create(Con, 'claims');
    FopClaims.Table.PrimaryKeys.DelimitedText:='ckey,claimant';
    FopClaims.FieldQuote:='`';
    { The entity string properties carry UTF-8 on any system code page }
    FopClaims.UseUtf8:=True;
  end;
  Result:=FopClaims;
end;

function TBotORM.GetopVerdicts: TopfVerdicts;
begin
  if not Assigned(FopVerdicts) then
  begin
    FopVerdicts:=TopfVerdicts.Create(Con, 'verdicts');
    FopVerdicts.Table.PrimaryKeys.DelimitedText:='ckey';
    FopVerdicts.FieldQuote:='`';
    FopVerdicts.UseUtf8:=True;
  end;
  Result:=FopVerdicts;
end;

function TBotORM.GetClaim: TClaim;
begin
  Result:=opClaims.Entity;
end;

function TBotORM.GetVerdict: TVerdict;
begin
  Result:=opVerdicts.Entity;
end;

function TBotORM.GetopUsers: TopfBotUsers;
begin
  if not Assigned(FopUsers) then
  begin
    FopUsers:=TopfBotUsers.Create(Con, 'users');
    FopUsers.Table.PrimaryKeys.Text:='id';
    FopUsers.FieldQuote:='`';
    FopUsers.UseUtf8:=True;
  end;
  Result:=FopUsers;
end;

function TBotORM.GetReaction: TTelegramReaction;
begin
  Result:=opReactions.Entity;
end;

function TBotORM.GetopMessages: TopfMessages;
begin
  if not Assigned(FopMessages) then
  begin
    FopMessages:=TopfMessages.Create(Con, 'messages');
    FopMessages.Table.PrimaryKeys.DelimitedText:='chat,message';
    FopMessages.FieldQuote:='`';
    FopMessages.UseUtf8:=True;
  end;
  Result:=FopMessages;
end;

function TBotORM.GetopReactions: TopfReactions;
begin
  if not Assigned(FopReactions) then
  begin
    FopReactions:=TopfReactions.Create(Con, 'reactions');
    FopReactions.Table.PrimaryKeys.DelimitedText:='chat,user';
    FopReactions.FieldQuote:='`';
    FopReactions.UseUtf8:=True;
  end;
  Result:=FopReactions;
end;

function TBotORM.GetopComplaints: TopfComplaints;
begin
  if not Assigned(FopComplaints) then
  begin
    FopComplaints:=TopfComplaints.Create(Con, 'complaints');
    FopComplaints.Table.PrimaryKeys.DelimitedText:='id';
    FopComplaints.FieldQuote:='`';
    FopComplaints.UseUtf8:=True;
  end;
  Result:=FopComplaints;
end;

function TBotORM.GetMessage: TTelegramMessage;
begin
  Result:=opMessages.Entity;
end;

function TBotORM.GetopChatMembers: TopfChatMembers;
begin
  if not Assigned(FopChatMembers) then
  begin
    FopChatMembers:=TopfChatMembers.Create(Con, 'chatmembers');
    FopChatMembers.Table.PrimaryKeys.DelimitedText:='chat,user';
    FopChatMembers.FieldQuote:='`';
    FopChatMembers.UseUtf8:=True;
  end;
  Result:=FopChatMembers;
end;

function TBotORM.GetopMemberships: TopfMemberships;
begin
  if not Assigned(FopMemberships) then
  begin
    FopMemberships:=TopfMemberships.Create(Con, 'memberships');
    FopMemberships.Table.PrimaryKeys.DelimitedText:='chat,user';
    FopMemberships.FieldQuote:='`';
    FopMemberships.UseUtf8:=True;
  end;
  Result:=FopMemberships;
end;

function TBotORM.Con: TdSQLdbConnector;

  procedure DBConnect;
  begin
    FCon.Database:= FDBConfig.Database;
    FCon.User:=     FDBConfig.User;
    FCon.Host:=     FDBConfig.Host;
    FCon.Password:= FDBConfig.Password;
    FCon.Driver :=  FDBConfig.Driver;
  end;

begin
  if not Assigned(FCon) then
  begin
    EnterCriticalSection(_DBConnectLock);
    try
      { Re-check under the lock: a parallel thread can have completed the
        whole setup while this one waited for the lock }
      if not Assigned(FCon) then
      begin
        FCon := TdSQLdbConnector.Create(nil);
        FCon.Logger.Active := FDBConfig.Logger.Active;
        DBConnect;
        if FDBConfig.Logger.FileName.IsEmpty then
          FCon.Logger.FileName := _LogDir+FLogFileName
        else
          FCon.Logger.FileName := _LogDir+FDBConfig.Logger.FileName;
        { Establish the connection right here, serialized process-wide: left
          to its lazy connect, the first queries of two concurrent requests
          would run the client library's not-thread-safe initialization
          together }
        FCon.Connected:=True;
      end;
    finally
      LeaveCriticalSection(_DBConnectLock);
    end;
  end;
  Result := FCon;
end;

procedure TBotORM.Reconnect;
begin
  EnterCriticalSection(_DBConnectLock);
  try
    Con.Connected:=False;
    Con.Connected:=True;
  finally
    LeaveCriticalSection(_DBConnectLock);
  end;
end;

class procedure TBotORM.CreateDB(aConnection: TdSQLdbConnector);
begin
  { #todo : Create tables }
end;

procedure TBotORM.RunWrite(aProc: TdTransactionProc);
var
  aOwned: Boolean;
begin
  { The unit owns its transaction: the library scope adopts the implicit one
    a preceding read may have started (or opens a fresh one), commits it on
    success and rolls it back on error; a nested unit joins the outer scope
    and neither starts nor commits anything. Ownership is captured at entry,
    while no scope is running yet: the library rolls a joined transaction
    back before the error reaches this frame, so the explicit flag has
    already fallen by the time the except runs - a check against the live
    flag would let a nested settlement retry alone, committing claims for a
    verdict the rollback just erased. Only the unit that owned the scope
    retries after a transient disconnect: it reconnects and replays the
    whole unit, the nested write leaving the replay to its outer unit as a
    whole }
  aOwned:=not Con.ExplicitTransaction;
  try
    Con.RunInTransaction(aProc);
  except
    on E: ESQLDatabaseError do
      if aOwned and CheckDisconnectErr(E.Message) then
      begin
        Con.Logger.Log(ltCustom,
          'RunWrite. Warning: the error occurred during connection. Try reconnecting again');
        Con.Connected:=False;
        Con.Connected:=True;
        Con.RunInTransaction(aProc);
      end
      else
        raise;
  end;
end;

procedure TBotORM.DoAddChatMembers;
var
  aUserID: Int64;
begin
  for aUserID in FBatchUsers do
    AddChatMember(FBatchChat, aUserID, FBatchModerator);
end;

procedure TBotORM.DoAddComplaint;
begin
  opComplaints.Add(True);
end;

procedure TBotORM.DoClearModerators;
var
  aChatMember: TChatMember;
begin
  for aChatMember in FClearList do
    opChatMembers.Remove(aChatMember);
end;

{ The insert of a row whose key a concurrent webhook delivery has just
  taken turns into the update of that row; a lost connection is RunWrite's
  to retry }
procedure TBotORM.DoSaveMessage;
begin
  if FEntityInsertMode then
    try
      opMessages.Add(False)
    except
      on E: ESQLDatabaseError do
        if CheckDuplicateKeyErr(E.Message) then
          opMessages.Modify(False)
        else
          raise;
    end
  else
    opMessages.Modify(False);
end;

procedure TBotORM.DoSaveReaction;
begin
  if FEntityInsertMode then
    try
      opReactions.Add(False)
    except
      on E: ESQLDatabaseError do
        if CheckDuplicateKeyErr(E.Message) then
          opReactions.Modify(False)
        else
          raise;
    end
  else
    opReactions.Modify(False);
end;

procedure TBotORM.DoSaveUser;
begin
  if FEntityInsertMode then
    opUsers.Add(False)
  else
    opUsers.Modify(False);
end;

procedure TBotORM.DoModifyChatMember;
begin
  opChatMembers.Modify(False);
end;

procedure TBotORM.DoResetNotifyErrors;
var
  aChat: Int64;
begin
  for aChat in FStaleChats do
  begin
    opChatMembers.Entity.Chat:=aChat;
    opChatMembers.Entity.User:=FResetUser;
    if opChatMembers.Get() then
    begin
      opChatMembers.Entity.NotifyOk:=True;
      opChatMembers.Modify(False);
    end;
  end;
end;

procedure TBotORM.DoAddMembership;
begin
  opMemberships.Add(False);
end;

procedure TBotORM.DoSaveClaim;
begin
  if FEntityInsertMode then
    opClaims.Add(False)
  else
    opClaims.Modify(False);
end;

{ The verdict write and the settlement of its claims hold one transaction:
  a crash between them can no longer leave a verdict whose claims stayed
  pending }
procedure TBotORM.DoApplyVerdictAndSettle;
begin
  if FVerdictIsInsert then
    opVerdicts.Add(False)
  else
    opVerdicts.Modify(False);
  SettleClaims(FSettleKey, FSettleIsSpam, FSettleOverturn);
end;

procedure TBotORM.DoSettleClaims;
var
  aClaims: TopfClaims.TEntities;
  aClaim: TClaim;
  aClaimants, aDeltas: TInt64List;
  aCrit: TdCriteria;
  aDelta, i: Integer;
  aIsNew: Boolean;
begin
  aClaimants:=TInt64List.Create;
  aDeltas:=TInt64List.Create;
  aClaims:=TopfClaims.TEntities.Create;
  aCrit:=TdCriteria.Create;
  try
    { The rows are decided in place before any write: every claim carries
      its new status straight from this walk, and the writes go through the
      entity-parameter Modify, which never touches the shared ORM entity -
      the walks over the list stay intact }
    aCrit.Eq('ckey', FSettleKey);
    opClaims.Find(aClaims, aCrit);
    if aClaims.Count>0 then
      for aClaim in aClaims do
      begin
        aDelta:=0;
        if aClaim.Status=_csPending then
        begin
          { The verdict rewards the reports pointing its way and penalizes
            the others, like a moderator verdict does to /spam complaints }
          if (aClaim.IsSpam=_msSpam)=FSettleIsSpam then
          begin
            aClaim.Status:=_csConfirmed;
            aDelta:=1;
          end
          else begin
            aClaim.Status:=_csRefuted;
            aDelta:=-_Penalty;
          end;
        end
        else if FSettleOverturn then
          if aClaim.Status=_csConfirmed then
          begin
            { The first verdict is taken back, and its reward with it }
            aClaim.Status:=_csWithdrawn;
            aDelta:=-1;
          end
          else if aClaim.Status=_csRefuted then
          begin
            { Those the first verdict penalized were right: the penalty
              returns together with the reward }
            aClaim.Status:=_csConfirmed;
            aDelta:=_Penalty+1;
          end;
        if aDelta<>0 then
        begin
          aClaimants.Add(aClaim.Claimant);
          aDeltas.Add(aDelta);
        end;
      end;
    for i:=0 to aClaimants.Count-1 do
    begin
      aIsNew:=not GetUserByID(aClaimants[i]);
      opUsers.Entity.Rate:=opUsers.Entity.Rate+aDeltas[i];
      SaveUser(aIsNew);
    end;
    { A settled row is the one whose status left pending: the list row feeds
      the update its composite key for the WHERE and the new status for the
      SET, no per-claim read back through the shared entity in between }
    for aClaim in aClaims do
      if aClaim.Status<>_csPending then
        opClaims.Modify(aClaim);
  finally
    aCrit.Free;
    aClaims.Free;
    aDeltas.Free;
    aClaimants.Free;
  end;
end;

function TBotORM.GetUser: TBotUser;
begin
  Result:=opUsers.Entity;
end;

procedure TBotORM.AddChatMember(aChat, aUser: Int64; aModerator: Boolean);
begin
  opChatMembers.Entity.Chat:=aChat;
  opChatMembers.Entity.User:=aUser;
  opChatMembers.Entity.Moderator:=aModerator;
  opChatMembers.Add(False);
end;

procedure TBotORM.AddChatMembers(aChat: Int64; aModerator: Boolean; aUsers: TInt64List);
begin
  FBatchChat:=aChat;
  FBatchModerator:=aModerator;
  FBatchUsers:=aUsers;
  RunWrite(@DoAddChatMembers);
end;

procedure TBotORM.AddComplaint(aComplainant, aInspectedChat: Int64; aInspectedMessage: Integer);
var
  aCrit: TdCriteria;
begin
  with opComplaints do
  begin
    Entity.Chat:=       aInspectedChat;
    Entity.Message:=    aInspectedMessage;
    Entity.Complainant:=aComplainant;
    aCrit:=TdCriteria.Create;
    try
      aCrit.Eq('chat', aInspectedChat).Eq('message', aInspectedMessage).
        Eq('complainant', aComplainant);
      if Find(aCrit) then
        Exit;
    finally
      aCrit.Free;
    end;
    Entity.CreatedAt:=DateTimeToUnix(Now, False);
    RunWrite(@DoAddComplaint);
    Con.Logger.LogFmt(ltCustom, '#DebugInfo: сomplaint (chat #%d, message #%d, complainant #%d) has been added',
      [aInspectedChat, aInspectedMessage, aComplainant]);
  end;
end;

procedure TBotORM.ClearModeratorsForChat(aChat: Int64);
var
  aChatMembers: TopfChatMembers.TEntities;
begin
  aChatMembers:=TopfChatMembers.TEntities.Create();
  try
    GetModeratorsByChat(aChat, aChatMembers);
    FClearList:=aChatMembers;
    RunWrite(@DoClearModerators);
  finally
    aChatMembers.Free;
  end;
end;

  { You must to notify administrators if there is no yet the inspected message
    or if a spam command is sending by patrol member }
procedure TBotORM.GetNSaveMessage(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
  aInspectedMessage: Integer; out aIsFirstComplaint: Boolean; aSpamStatus: Integer);
begin
  aIsFirstComplaint:=not GetMessage(aInspectedChat, aInspectedMessage); // Notify if there is a first complaint
  { No need to save message if there is not a first complaint and SpamStatus is unknown }
  if not aIsFirstComplaint and (aSpamStatus=Message.IsSpam) then
    Exit;
  Message.User:=aInspectedUser;
  Message.IsSpam:=aSpamStatus;
  Message.Executor:=aExecutor;
  Message.UserName:=aInspectedUserName;
  if aIsFirstComplaint then
    Message.CreatedAt:=DateTimeToUnix(Now, False);
  FEntityInsertMode:=aIsFirstComplaint;
  RunWrite(@DoSaveMessage);
end;


{ aIsFirstComplain - first reaction of the user in the chat }

procedure TBotORM.GetNSaveReaction(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
  aInspectedMessage: Integer; out aIsFirstReaction: Boolean; aSpamStatus: Integer);
begin
  aIsFirstReaction:=not GetReaction(aInspectedChat, aInspectedUser); // Notify if there is a first reaction in the chat
  { No need to save reaction if there is not a first reaction and SpamStatus is unknown }
  if not aIsFirstReaction and (aSpamStatus=Reaction.IsSpam) then
    Exit;
  Reaction.User:=aInspectedUser;
  Reaction.IsSpam:=aSpamStatus;
  Reaction.Executor:=aExecutor;
  Reaction.Message:=aInspectedMessage;
  Reaction.UserName:=aInspectedUserName;
  if aIsFirstReaction then
    Reaction.CreatedAt:=DateTimeToUnix(Now, False);
  FEntityInsertMode:=aIsFirstReaction;
  RunWrite(@DoSaveReaction);
end;

procedure TBotORM.AddMessage(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
  aInspectedMessage: Integer; aSpamStatus: Integer; aIsReaction: Boolean);
var
  aEntity: TTelegramMessageRoot;
  aFound: Boolean;
begin
  if aIsReaction then
    aEntity:=Reaction
  else
    aEntity:=Message;
  { Reactions of the same user in the same chat share one primary key row:
    a second reaction must update the stored one, not fail on a duplicate }
  if aIsReaction then
    aFound:=GetReaction(aInspectedChat, aInspectedUser)
  else
    aFound:=GetMessage(aInspectedChat, aInspectedMessage);
  aEntity.Chat:=   aInspectedChat;
  aEntity.Message:=aInspectedMessage;
  aEntity.User:=aInspectedUser;
  aEntity.IsSpam:=aSpamStatus;
  aEntity.Executor:=aExecutor;
  aEntity.UserName:=aInspectedUserName;
  if not aFound then
    aEntity.CreatedAt:=DateTimeToUnix(Now, False);
  FEntityInsertMode:=not aFound;
  if aIsReaction then
    RunWrite(@DoSaveReaction)
  else
    RunWrite(@DoSaveMessage);
end;

procedure TBotORM.ModifyMessage(aIsSpam: Boolean; aExecutor: Int64);
begin
  if aIsSpam then
    Message.IsSpam:=_msSpam
  else
    Message.IsSpam:=_msNotSpam;
  Message.Executor:=aExecutor;
  FEntityInsertMode:=False;
  RunWrite(@DoSaveMessage);
end;

procedure TBotORM.ModifyReaction(aIsSpam: Boolean);
begin
  if aIsSpam then
    Reaction.IsSpam:=_msSpam
  else
    Reaction.IsSpam:=_msNotSpam;
  FEntityInsertMode:=False;
  RunWrite(@DoSaveReaction);
end;

constructor TBotORM.Create(aDBConf: TDBConf);
begin
  FDBConfig:=aDBConf;
  FLogFileName:='db_sql.log';
end;

destructor TBotORM.Destroy;
begin
  FopReactions.Free;
  FopChatMembers.Free;
  FopComplaints.Free;
  FopMemberships.Free;
  FopMessages.Free;
  FopUsers.Free;
  FopVerdicts.Free;
  FopClaims.Free;
  { The connector destructor releases its client library reference: that
    decrement must not interleave with a parallel connection setup, so it
    runs under the same lock. With the startup reference held by global.pas
    RefCount never reaches zero, hence no unload happens here }
  EnterCriticalSection(_DBConnectLock);
  try
    FCon.Free;
  finally
    LeaveCriticalSection(_DBConnectLock);
  end;
  inherited Destroy;
end;

procedure TBotORM.UpdateRatings(aChatID: Int64; aMsgID: LongInt; aIsSpam: Boolean; aIsRollback: Boolean;
  aExecutor: Int64);
var
  aComplaints: TopfComplaints.TEntities;
  aComplaint: TComplaint;
  aCrit: TdCriteria;
  aRate: Integer;
  aIsNew: Boolean;
begin
  aComplaints:=TopfComplaints.TEntities.Create();
  aCrit:=TdCriteria.Create;
  try
    aCrit.Eq('chat', aChatID).Eq('message', aMsgID);
    if opComplaints.Find(aComplaints, aCrit) then
      for aComplaint in aComplaints do
      begin
        aIsNew:=not GetUserByID(aComplaint.Complainant);
        aRate:=opUsers.Entity.Rate;
        if aIsSpam then
        begin
          if not aIsRollback then
            Inc(aRate)
          else begin
            Dec(aRate);
            { Zeroing guard rating }
            if aExecutor=aComplaint.Complainant then
              aRate:=0;
          end;
        end
        else begin
          if not aIsRollback then
            Dec(aRate, _Penalty)
          else
            Inc(aRate, _Penalty);
        end;
        opUsers.Entity.Rate:=aRate;
        SaveUser(aIsNew);
      end;
  finally
    aCrit.Free;
    aComplaints.Free;
  end;
end;
   { We assign an Appearance only if it is 0 (not defined yet) }
procedure TBotORM.SaveUserAppearance(aIsNew: Boolean);
begin
  if opUsers.Entity.Appearance=0 then
    SaveUser(aIsNew);
end;

procedure TBotORM.SaveUserSpamStatus(aUserID: Int64; const aUserName: String; aIsSpammer: Boolean);
var
  aIsNew: Boolean;
begin
  aIsNew:=not GetUserByID(aUserID);
  User.Name:=aUserName;
  if aIsSpammer then
    opUsers.Entity.Spammer:=_msSpam
  else                       
    opUsers.Entity.Spammer:=_msNotSpam;
  SaveUser(aIsNew);
end;

procedure TBotORM.SaveUser(aIsNew: Boolean);
begin
  if User.Appearance=0 then
    User.AppearanceAsDateTime:=Now;
  FEntityInsertMode:=aIsNew;
  RunWrite(@DoSaveUser);
end;

function TBotORM.GetUserByID(aUserID: Int64): Boolean;
begin
  opUsers.Entity.ID:=aUserID;
  Result:=opUsers.Get();
  if not Result then
    opUsers.Entity.Clear;
end;

function TBotORM.IsModerator(aChat, aUser: Int64): Boolean;
begin
  Result:=False;
  opChatMembers.Entity.Chat:=aChat;
  opChatMembers.Entity.User:=aUser;
  if opChatMembers.Get() then
    Result:=opChatMembers.Entity.Moderator;
end;

function TBotORM.IsModeratorOfMember(aUser, aMember: Int64): Boolean;
var
  aChats: TopfMemberships.TEntities;
  aMembership: TMembership;
  aCrit: TdCriteria;
begin
  Result:=False;
  if (aUser=0) or (aMember=0) then
    Exit;
  aChats:=TopfMemberships.TEntities.Create;
  aCrit:=TdCriteria.Create;
  try
    aCrit.Eq('user', aMember);
    if not opMemberships.Find(aChats, aCrit) then
      Exit;
    { IsModerator reads another table, so the membership list stays valid
      while it is walked }
    for aMembership in aChats do
      if IsModerator(aMembership.Chat, aUser) then
        Exit(True);
  finally
    aCrit.Free;
    aChats.Free;
  end;
end;

function TBotORM.GetClaim(const aKey: String; aClaimant: Int64): Boolean;

  function RetryGet: Boolean;
  begin
    Con.Logger.Log(ltCustom,
      'GetClaim. Warning: the error occurred during connection. Try reconnecting again');
    Con.Connected:=False;
    Con.Connected:=True;
    Result:=opClaims.Get();
  end;

begin
  Claim.CKey:=aKey;
  Claim.Claimant:=aClaimant;
  try
    Result:= opClaims.Get();
  except
    on E: ESQLDatabaseError do
      if not CheckDisconnectErr(E.Message) then
        raise
      else
        Result:=RetryGet;
  end;
  if not Result then
    Claim.Clear;
end;

function TBotORM.SaveClaim(const aKey: String; aClaimant, aAuthor, aChat: Int64; aMessage: Integer;
  aIsSpam: Boolean): TClaimOutcome;

  function Direction: Integer;
  begin
    if aIsSpam then
      Result:=_msSpam
    else
      Result:=_msNotSpam;
  end;

begin
  if GetClaim(aKey, aClaimant) then
  begin
    if (Claim.Status<>_csPending) or (Claim.IsSpam=Direction) then
      Exit(scUnchanged);
    { A pending report follows the latest press }
    Claim.IsSpam:=Direction;
    FEntityInsertMode:=False;
  end
  else begin
    Claim.Author:=aAuthor;
    Claim.Chat:=aChat;
    Claim.Message:=aMessage;
    Claim.IsSpam:=Direction;
    Claim.Status:=_csPending;
    Claim.CreatedAt:=DateTimeToUnix(Now, False);
    FEntityInsertMode:=True;
  end;
  RunWrite(@DoSaveClaim);
  Result:=scPending;
  if FindVerdict(aKey) then
  begin
    { The verdict in force decides the report on the spot }
    SettleClaims(aKey, Verdict.IsSpam=_msSpam, False);
    if GetClaim(aKey, aClaimant) and (Claim.Status<>_csPending) then
      Result:=scSettled;
  end;
end;

function TBotORM.FindVerdict(const aKey: String): Boolean;
begin
  Verdict.CKey:=aKey;
  Result:=opVerdicts.Get();
  if not Result then
    Verdict.Clear;
end;

procedure TBotORM.SettleClaims(const aKey: String; aVerdictIsSpam, aOverturn: Boolean);
begin
  FSettleKey:=aKey;
  FSettleIsSpam:=aVerdictIsSpam;
  FSettleOverturn:=aOverturn;
  RunWrite(@DoSettleClaims);
end;

function TBotORM.ApplyVerdict(const aKey: String; aIsSpam: Boolean; aExecutor: Int64): TVerdictOutcome;

  function Direction: Integer;
  begin
    if aIsSpam then
      Result:=_msSpam
    else
      Result:=_msNotSpam;
  end;

var
  aOverturn: Boolean;
begin
  if FindVerdict(aKey) then
  begin
    if Verdict.Overturned then
      Exit(voFinal);
    if Verdict.IsSpam=Direction then
      Exit(voDuplicate);
    { The opposite verdict replaces the first one, once }
    aOverturn:=True;
    Verdict.IsSpam:=Direction;
    Verdict.Executor:=aExecutor;
    Verdict.Overturned:=True;
    FVerdictIsInsert:=False;
  end
  else begin
    aOverturn:=False;
    Verdict.CKey:=aKey;
    Verdict.IsSpam:=Direction;
    Verdict.Executor:=aExecutor;
    Verdict.Overturned:=False;
    Verdict.CreatedAt:=DateTimeToUnix(Now, False);
    FVerdictIsInsert:=True;
  end;
  FSettleKey:=aKey;
  FSettleIsSpam:=aIsSpam;
  FSettleOverturn:=aOverturn;
  try
    RunWrite(@DoApplyVerdictAndSettle);
  except
    on E: ESQLDatabaseError do
      if CheckDuplicateKeyErr(E.Message) then
      begin
        { A concurrent verdict on the same content was stored first: the
          rollback kept nothing of ours and it has settled the claims
          already }
        FindVerdict(aKey);
        Exit(voDuplicate);
      end
      else
        raise;
  end;
  if aOverturn then
    Result:=voOverturn
  else
    Result:=voNew;
end;

function TBotORM.ModifyMessageIfNotChecked(aIsSpam: Boolean; aExecutor: Int64): Boolean;
begin
  Result:=Message.IsSpam=_msUnknown;
  if Result then
    ModifyMessage(aIsSpam, aExecutor);
end;

function TBotORM.GetMessage(aInspectedChat: Int64; aInspectedMessage: Integer): Boolean;

  function RetryGet: Boolean;
  begin
    Con.Logger.Log(ltCustom,
      'GetMessage. Warning: the error occurred during connection. Try reconnecting again');
    Con.Connected:=False;
    Con.Connected:=True;
    Result:=opMessages.Get();
  end;

begin
  Message.Chat:=   aInspectedChat;
  Message.Message:=aInspectedMessage;
  try
    Result:= opMessages.Get();
  except
    on E: ESQLDatabaseError do
      if not CheckDisconnectErr(E.Message) then
        raise
      else
        Result:=RetryGet;
  end;
  if not Result then
    Message.Clear;
end;

procedure TBotORM.GetModeratorsByChat(aChat: Int64; aModerators: TopfChatMembers.TEntities);
var
  aCrit: TdCriteria;
begin
  aCrit:=TdCriteria.Create;
  try
    aCrit.Eq('chat', aChat);
    opChatMembers.Find(aModerators, aCrit);
  finally
    aCrit.Free;
  end;
end;

{ Moderators marked as unreachable by a previous notification attempt }
procedure TBotORM.GetUndeliverableModerators(aChat: Int64; aUsers: TInt64List);
var
  aModerators: TopfChatMembers.TEntities;
  aChatMember: TChatMember;
  aCrit: TdCriteria;
begin
  aModerators:=TopfChatMembers.TEntities.Create;
  aCrit:=TdCriteria.Create;
  try
    { Moderator and deliverability ride the query: the criteria render them
      into the WHERE as bound parameters, the walk just hands out users }
    aCrit.Eq('chat', aChat).Eq('moderator', True).Eq('notifyok', False);
    opChatMembers.Find(aModerators, aCrit);
    for aChatMember in aModerators do
      aUsers.Add(aChatMember.User);
  finally
    aCrit.Free;
    aModerators.Free;
  end;
end;

procedure TBotORM.MarkModeratorUndeliverable(aChat, aUser: Int64);
begin
  opChatMembers.Entity.Chat:=aChat;
  opChatMembers.Entity.User:=aUser;
  if not opChatMembers.Get() then
    Exit;
  opChatMembers.Entity.NotifyOk:=False;
  RunWrite(@DoModifyChatMember);
end;

procedure TBotORM.GetModeratedChats(aUser: Int64; aChats: TopfChatMembers.TEntities);
var
  aCrit: TdCriteria;
begin
  aCrit:=TdCriteria.Create;
  try
    aCrit.Eq('user', aUser);
    opChatMembers.Find(aChats, aCrit);
  finally
    aCrit.Free;
  end;
end;

procedure TBotORM.GetModeratedChatList(aChats: TInt64List);
var
  aChatMember: TChatMember;
  aCrit: TdCriteria;
  aRows: TopfChatMembers.TEntities;
begin
  { The criteria stay empty: the table is small, the walk deduplicates }
  aRows:=TopfChatMembers.TEntities.Create;
  aCrit:=TdCriteria.Create;
  try
    opChatMembers.Find(aRows, aCrit);
    for aChatMember in aRows do
      if aChatMember.Moderator and (aChats.IndexOf(aChatMember.Chat)<0) then
        aChats.Add(aChatMember.Chat);
  finally
    aCrit.Free;
    aRows.Free;
  end;
end;

procedure TBotORM.SetUserNotify(aChat, aUser: Int64; aOn: Boolean);
begin
  opChatMembers.Entity.Chat:=aChat;
  opChatMembers.Entity.User:=aUser;
  if not opChatMembers.Get() then
    Exit;
  opChatMembers.Entity.NotifyOn:=aOn;
  if aOn then
    opChatMembers.Entity.NotifyOk:=True;
  RunWrite(@DoModifyChatMember);
end;

procedure TBotORM.SetUserJoinNotify(aChat, aUser: Int64; aOn: Boolean);
begin
  opChatMembers.Entity.Chat:=aChat;
  opChatMembers.Entity.User:=aUser;
  if not opChatMembers.Get() then
    Exit;
  opChatMembers.Entity.JoinNotify:=aOn;
  if aOn then
    opChatMembers.Entity.NotifyOk:=True;
  RunWrite(@DoModifyChatMember);
end;

{ The rows to fix are collected before any entity reuse: walking TEntities
  while the shared ORM entity is repositioned corrupts the walk }
procedure TBotORM.ResetNotifyErrors(aUser: Int64);
var
  aChats: TopfChatMembers.TEntities;
  aStale: TInt64List;
  aChatMember: TChatMember;
  aCrit: TdCriteria;
begin
  aChats:=TopfChatMembers.TEntities.Create;
  aStale:=TInt64List.Create;
  aCrit:=TdCriteria.Create;
  try
    { The undelivered rows ride the query: the criteria carry the notifyok
      term as a bound parameter, so every loaded row is stale and the walk
      just collects its chats }
    aCrit.Eq('user', aUser).Eq('notifyok', False);
    opChatMembers.Find(aChats, aCrit);
    if aChats.Count=0 then
      Exit;
    for aChatMember in aChats do
      aStale.Add(aChatMember.Chat);
    FStaleChats:=aStale;
    FResetUser:=aUser;
    RunWrite(@DoResetNotifyErrors);
  finally
    aCrit.Free;
    aStale.Free;
    aChats.Free;
  end;
end;

{ Remembers when the user joined the chat for the first time.
  Repeated joins (leave/join cycles) do not refresh the appearance,
  so long-time members who rejoin are not treated as newbies }
procedure TBotORM.SaveMembershipAppearance(aChat, aUser: Int64);
begin
  opMemberships.Entity.Chat:=aChat;
  opMemberships.Entity.User:=aUser;
  if opMemberships.Get() then
    Exit;
  opMemberships.Entity.Appearance:=DateTimeToUnix(Now, False);
  RunWrite(@DoAddMembership);
end;

{ A user is a newbie only in the chat they joined recently. Being first seen
  (or joining another chat) does not make one a newbie here }
function TBotORM.IsNewbieInChat(aChat, aUserID: Int64): Boolean;
begin
  Result:=False;
  if not GetUserByID(aUserID) then
    Exit;
  if (User.Rate>=1) or (User.Spammer=_msNotSpam) then
    Exit;
  opMemberships.Entity.Chat:=aChat;
  opMemberships.Entity.User:=aUserID;
  if not opMemberships.Get() then
    Exit;
  Result:=(Now-UnixToDateTime(opMemberships.Entity.Appearance, False))<=Conf.NewbieDays;
end;

function TBotORM.GetReaction(aInspectedChat, aInspectedUser: Int64): Boolean;
begin
  Reaction.Chat:=   aInspectedChat;
  Reaction.User:=   aInspectedUser;
  Result:= opReactions.Get();
  if not Result then
    Reaction.Clear;
end;

function TBotORM.UserByID(aUserID: Int64): TBotUser;
begin
  GetUserByID(aUserID);
  Result:=opUsers.Entity;
end;

initialization
  InitCriticalSection(_DBConnectLock);
  { global's initialization has already run before this one and loaded the
    binding once for good (InitialiseMysql), so the library is up here and
    this re-assertion of mysql_library_init is an idempotent no-op, kept
    only as a fallback if the startup pre-init is ever dropped }
  if Assigned(mysql80dyn.mysql_library_init) then
    mysql80dyn.mysql_library_init(0, nil, nil);

finalization
  DoneCriticalSection(_DBConnectLock);

end.

