unit adminhelper_orm;

{$mode ObjFPC}{$H+}

interface

uses
  dSQLdbBroker, SysUtils, classes, fgl, brk_tg_config, adminhelper_conf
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

  TopfBotUsers = specialize TdGSQLdbEntityOpf<TBotUser>;
  TopfMessages = specialize TdGSQLdbEntityOpf<TTelegramMessage>;
  TopfReactions = specialize TdGSQLdbEntityOpf<TTelegramReaction>;
  TopfComplaints = specialize TdGSQLdbEntityOpf<TComplaint>;
  TopfChatMembers = specialize TdGSQLdbEntityOpf<TChatMember>;
  TopfMemberships = specialize TdGSQLdbEntityOpf<TMembership>;

  TInt64List = specialize TFPGList<Int64>;

  { TBotORM }

  TBotORM = class
  private
    FCon: TdSQLdbConnector;
    FDBConfig: TDBConf;
    FLogFileName: String;
    FopChatMembers: TopfChatMembers;
    FopComplaints: TopfComplaints;
    FopMemberships: TopfMemberships;
    FopMessages: TopfMessages;
    FopReactions: TopfReactions;
    FopUsers: TopfBotUsers;
    procedure AddChatMember(aChat, aUser: Int64; aModerator: Boolean); // Without Apply table
    function Con: TdSQLdbConnector;
    class procedure CreateDB({%H-}aConnection: TdSQLdbConnector);
    function GetMessage: TTelegramMessage;
    function GetopChatMembers: TopfChatMembers;
    function GetopComplaints: TopfComplaints;
    function GetopMemberships: TopfMemberships;
    function GetopMessages: TopfMessages;
    function GetopReactions: TopfReactions;
    function GetopUsers: TopfBotUsers;
    function GetReaction: TTelegramReaction;
    function GetUser: TBotUser;
  protected
    property opMessages: TopfMessages read GetopMessages;
    property opReactions: TopfReactions read GetopReactions;
    property opComplaints: TopfComplaints read GetopComplaints;
    property opChatMembers: TopfChatMembers read GetopChatMembers;
    property opMemberships: TopfMemberships read GetopMemberships;
    property opUsers: TopfBotUsers read GetopUsers;
  public
    procedure AddChatMembers(aChat: Int64; aModerator: Boolean; aUsers: TInt64List);
    procedure AddComplaint(aComplainant, aInspectedChat: Int64; aInspectedMessage: Integer);
    procedure ClearModeratorsForChat(aChat: Int64);
    constructor Create(aDBConf: TDBConf);
    destructor Destroy; override;
    function GetMessage(aInspectedChat: Int64; aInspectedMessage: Integer): Boolean;
    procedure GetModeratorsByChat(aChat: Int64; aModerators: TopfChatMembers.TEntities);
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
  end;

const
    _msUnknown = 0;
    _msSpam    = 1;
    _msNotSpam = -1;

    _Penalty = 6;

{ True for transient connection failures: reconnecting and retrying the query
  helps; anything else (bad SQL, schema mismatch) must propagate }
function CheckDisconnectErr(const aErrMessage: string): Boolean;
{ True when the insert lost a race against a concurrent webhook delivery }
function CheckDuplicateKeyErr(const aErrMessage: string): Boolean;

implementation

uses
  dOpf, DateUtils, SQLDB, mysql80dyn, global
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

{ TBotORM }

function TBotORM.GetopUsers: TopfBotUsers;
begin
  if not Assigned(FopUsers) then
  begin
    FopUsers:=TopfBotUsers.Create(Con, 'users');
    FopUsers.Table.PrimaryKeys.Text:='id';
    FopUsers.FieldQuote:='`';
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
var
  aUserID: Int64;
begin
  for aUserID in aUsers do
    AddChatMember(aChat, aUserID, aModerator);
  opChatMembers.Apply;
end;

procedure TBotORM.AddComplaint(aComplainant, aInspectedChat: Int64; aInspectedMessage: Integer);
begin
  with opComplaints do
  begin
    Entity.Chat:=       aInspectedChat;
    Entity.Message:=    aInspectedMessage;
    Entity.Complainant:=aComplainant;
    if Find('chat=:chat AND message=:message AND complainant=:complainant') then
      Exit;
    Entity.CreatedAt:=DateTimeToUnix(Now, False);
    Add(True);
    Apply;
    Con.Logger.LogFmt(ltCustom, '#DebugInfo: сomplaint (chat #%d, message #%d, complainant #%d) has been added',
      [aInspectedChat, aInspectedMessage, aComplainant]);
  end;
end;

procedure TBotORM.ClearModeratorsForChat(aChat: Int64);
var
  aChatMembers: TopfChatMembers.TEntities;
  aChatMember: TChatMember;
begin
  aChatMembers:=TopfChatMembers.TEntities.Create();
  try
    GetModeratorsByChat(aChat, aChatMembers);
    for aChatMember in aChatMembers do
      opChatMembers.Remove(aChatMember);
    opChatMembers.Apply;
  finally
    aChatMembers.Free;
  end;
end;

  { You must to notify administrators if there is no yet the inspected message
    or if a spam command is sending by patrol member }
procedure TBotORM.GetNSaveMessage(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
  aInspectedMessage: Integer; out aIsFirstComplaint: Boolean; aSpamStatus: Integer);

  procedure RetryAdd;
  begin
    Con.Logger.Log(ltCustom,
      'GetNSaveMessage. Warning: the error occurred during connection. Try reconnecting again');
    Con.Connected:=False;
    Con.Connected:=True;
    opMessages.Add(False);
  end;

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
  if aIsFirstComplaint then
    try
      opMessages.Add(False)
    except
      on E: ESQLDatabaseError do
        if CheckDuplicateKeyErr(E.Message) then
        begin
          { A concurrent webhook stored it first }
          opMessages.Modify(False)
        end
        else
          if not CheckDisconnectErr(E.Message) then
            raise
          else
            RetryAdd;
    end
  else
    opMessages.Modify(False);
  opMessages.Apply;
end;


{ aIsFirstComplain - first reaction of the user in the chat }

procedure TBotORM.GetNSaveReaction(const aInspectedUserName: String; aInspectedUser, aInspectedChat, aExecutor: Int64;
  aInspectedMessage: Integer; out aIsFirstReaction: Boolean; aSpamStatus: Integer);

  procedure RetryAdd;
  begin
    Con.Logger.Log(ltCustom,
      'GetNSaveReactions. Warning: the error occurred during connection. Try reconnecting again');
    Con.Connected:=False;
    Con.Connected:=True;
    opReactions.Add(False);
  end;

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
  if aIsFirstReaction then
    try
      opReactions.Add(False)
    except
      on E: ESQLDatabaseError do
        if CheckDuplicateKeyErr(E.Message) then
        begin
          { A concurrent webhook stored it first }
          opReactions.Modify(False)
        end
        else
          if not CheckDisconnectErr(E.Message) then
            raise
          else
            RetryAdd;
    end
  else
    opReactions.Modify(False);
  opReactions.Apply;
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
  if aIsReaction then
  begin
    if aFound then
      opReactions.Modify(False)
    else
      opReactions.Add(False);
    opReactions.Apply;
  end
  else begin
    if aFound then
      opMessages.Modify(False)
    else
      opMessages.Add(False);
    opMessages.Apply;
  end;
end;

procedure TBotORM.ModifyMessage(aIsSpam: Boolean; aExecutor: Int64);
begin
  if aIsSpam then
    Message.IsSpam:=_msSpam
  else
    Message.IsSpam:=_msNotSpam;
  Message.Executor:=aExecutor;
  opMessages.Modify(False);
  opMessages.Apply;
end;

procedure TBotORM.ModifyReaction(aIsSpam: Boolean);
begin
  if aIsSpam then
    Reaction.IsSpam:=_msSpam
  else
    Reaction.IsSpam:=_msNotSpam;
  opReactions.Modify(False);
  opReactions.Apply;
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
  aRate: Integer;
  aIsNew: Boolean;
begin
  opComplaints.Entity.Chat:=   aChatId;
  opComplaints.Entity.Message:=aMsgID;
  aComplaints:=TopfComplaints.TEntities.Create();
  try
    if opComplaints.Find(aComplaints, 'chat=:chat AND message=:message') then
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
  if aIsNew then
    opUsers.Add(False)
  else
    opUsers.Modify(False);
  opUsers.Apply;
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
begin
  opChatMembers.Entity.Chat:=aChat;
  opChatMembers.Find(aModerators, 'chat=:chat');
end;

{ Moderators marked as unreachable by a previous notification attempt }
procedure TBotORM.GetUndeliverableModerators(aChat: Int64; aUsers: TInt64List);
var
  aModerators: TopfChatMembers.TEntities;
  aChatMember: TChatMember;
begin
  aModerators:=TopfChatMembers.TEntities.Create;
  try
    opChatMembers.Entity.Chat:=aChat;
    if opChatMembers.Find(aModerators, 'chat=:chat') then
      for aChatMember in aModerators do
        if aChatMember.Moderator and not aChatMember.NotifyOk then
          aUsers.Add(aChatMember.User);
  finally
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
  opChatMembers.Modify(False);
  opChatMembers.Apply;
end;

procedure TBotORM.GetModeratedChats(aUser: Int64; aChats: TopfChatMembers.TEntities);
begin
  opChatMembers.Entity.User:=aUser;
  opChatMembers.Find(aChats, 'user=:user');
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
  opChatMembers.Modify(False);
  opChatMembers.Apply;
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
  opChatMembers.Modify(False);
  opChatMembers.Apply;
end;

{ The rows to fix are collected before any entity reuse: walking TEntities
  while the shared ORM entity is repositioned corrupts the walk }
procedure TBotORM.ResetNotifyErrors(aUser: Int64);
var
  aChats: TopfChatMembers.TEntities;
  aStale: TInt64List;
  aChatMember: TChatMember;
  aChat: Int64;
begin
  aChats:=TopfChatMembers.TEntities.Create;
  aStale:=TInt64List.Create;
  try
    opChatMembers.Entity.User:=aUser;
    if not opChatMembers.Find(aChats, 'user=:user') then
      Exit;
    for aChatMember in aChats do
      if not aChatMember.NotifyOk then
        aStale.Add(aChatMember.Chat);
    for aChat in aStale do
    begin
      opChatMembers.Entity.Chat:=aChat;
      opChatMembers.Entity.User:=aUser;
      if opChatMembers.Get() then
      begin
        opChatMembers.Entity.NotifyOk:=True;
        opChatMembers.Modify(False);
      end;
    end;
    if aStale.Count>0 then
      opChatMembers.Apply;
  finally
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
  opMemberships.Add(False);
  opMemberships.Apply;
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

