unit test.telegram_routes;
{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpjson, fpcunit, testutils, testregistry,
  tgtypes, telegram_cmn;

type
  TTestTelegramRoutes = class(TTestCase)
  private
    function SplitRoute(const aRoute: String): TStringList;
  published
    procedure SpamRouteFormat;
    procedure ReactionRouteFormat;
    procedure RollbackRoutesUseDistinctSymbols;
    procedure ReactionRollbackRouteFormat;
    procedure JoinRollbackRouteFormat;
    procedure RollbackRoutesStayDistinct;
    procedure ServiceRoutesFormat;
    procedure ProbablySpamRouteFormat;
    procedure NotifyRouteFormat;
    procedure GroupSettingsRouteFormat;
    procedure GroupSettingsJoinRouteFormat;
    procedure JoinSpamRouteFormat;
    procedure RightsHideRouteFormat;
    procedure SettingsBackRouteFormat;
    procedure MessageUrlForPublicChat;
    procedure MessageUrlForPrivateChat;
    procedure MessageUrlForUnresolvableChat;
  end;

implementation

function TTestTelegramRoutes.SplitRoute(const aRoute: String): TStringList;
begin
  Result:=TStringList.Create;
  Result.StrictDelimiter:=True;
  Result.Delimiter:=' ';
  Result.DelimitedText:=aRoute;
end;

procedure TTestTelegramRoutes.SpamRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdSpam(-1001149179557, 456119, True));
  try
    CheckEquals(4, aParts.Count, 'spam route must have 4 tokens');
    CheckEquals('spam', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('456119', aParts[2], 'message id token');
    CheckEquals('-1', aParts[3], 'verdict token (FPC BoolToStr form)');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.ReactionRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdReaction(-1001149179557, 8863364797, False));
  try
    CheckEquals(5, aParts.Count, 'reaction route must have 5 tokens');
    CheckEquals('spam', aParts[0], 'route prefix');
    CheckEquals('8863364797', aParts[2], 'user id token');
    CheckEquals('0', aParts[3], 'verdict token (FPC BoolToStr form)');
    CheckEquals('r', aParts[4], 'reaction marker');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.RollbackRoutesUseDistinctSymbols;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdSpamLastChecking(-1001, 42, True));
  try
    CheckEquals('rc', aParts[3], 'confirmation marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdSpamLastChecking(-1001, 42, False));
  try
    CheckEquals('r', aParts[3], 'rollback marker');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.ReactionRollbackRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdReactionRollback(-1001149179557, 8863364797, True));
  try
    CheckEquals(5, aParts.Count, 'reaction rollback route must have 5 tokens');
    CheckEquals('spam', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('8863364797', aParts[2], 'reaction author id token');
    CheckEquals('rc', aParts[3], 'confirmation marker');
    CheckEquals('r', aParts[4], 'reaction marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdReactionRollback(-1001149179557, 8863364797, False));
  try
    CheckEquals('r', aParts[3], 'rollback marker');
    CheckEquals('r', aParts[4], 'reaction marker (rollback)');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.JoinRollbackRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdJoinRollback(-1001149179557, 8863364797, True));
  try
    CheckEquals(4, aParts.Count, 'join rollback route must have 4 tokens');
    CheckEquals('jspam', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('8863364797', aParts[2], 'joined user id token');
    CheckEquals('rc', aParts[3], 'confirmation marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdJoinRollback(-1001149179557, 8863364797, False));
  try
    CheckEquals('r', aParts[3], 'rollback marker');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.RollbackRoutesStayDistinct;
begin
  { The reaction rollback must not degrade into the message rollback route:
    the two look up different tables, (chat,user) versus (chat,message),
    and the join ban has no stored row at all }
  AssertTrue('reaction and message rollbacks must differ',
    RouteCmdReactionRollback(-1001, 42, False)<>RouteCmdSpamLastChecking(-1001, 42, False));
  AssertTrue('reaction and message confirmations must differ',
    RouteCmdReactionRollback(-1001, 42, True)<>RouteCmdSpamLastChecking(-1001, 42, True));
  AssertTrue('reaction rollback must carry the reaction marker',
    RouteCmdReactionRollback(-1001, 42, False).EndsWith(' r'));
  AssertTrue('join rollback must keep the jspam prefix',
    RouteCmdJoinRollback(-1001, 42, False).StartsWith('jspam '));
  AssertTrue('join ban and join rollback must differ',
    RouteCmdJoinRollback(-1001, 42, False)<>RouteCmdJoinSpam(-1001, 42));
end;

procedure TTestTelegramRoutes.ServiceRoutesFormat;
begin
  CheckEquals('m UsrPrvcy', RouteMsgUsrPrvcy);
  CheckEquals('m CmplnntIsBt', RouteMsgCmplnntIsBt);
end;

procedure TTestTelegramRoutes.ProbablySpamRouteFormat;
var
  aParts: TStringList;
  aSpam, aHam: Double;
begin
  aParts:=SplitRoute(RouteMsgPrbblySpm(0.5, 0.25, False));
  try
    CheckEquals(4, aParts.Count, 'probability route must have 4 tokens');
    CheckEquals('m', aParts[0], 'route prefix');
    CheckEquals('PrbblySpm', aParts[1], 'probable-spam marker');
    AssertTrue('spam probability must survive the roundtrip',
      TryStrToFloat(aParts[2], aSpam) and (Abs(aSpam-0.5)<1e-9));
    AssertTrue('ham probability must survive the roundtrip',
      TryStrToFloat(aParts[3], aHam) and (Abs(aHam-0.25)<1e-9));
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteMsgPrbblySpm(1, 0, True));
  try
    CheckEquals(5, aParts.Count, 'emoji marker adds one token');
    CheckEquals('emj', aParts[4], 'emoji marker token');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.NotifyRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdNotify(-1001149179557, True));
  try
    CheckEquals(3, aParts.Count, 'notify route must have 3 tokens');
    CheckEquals('set', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('1', aParts[2], 'on token (Ord form, not FPC BoolToStr)');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdNotify(-1001149179557, False));
  try
    CheckEquals('0', aParts[2], 'off token');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.GroupSettingsRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdGroupSettings(-1001149179557));
  try
    CheckEquals(2, aParts.Count, 'group settings route must have 2 tokens');
    CheckEquals('gset', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdGroupSettings(-1001149179557, True));
  try
    CheckEquals(3, aParts.Count, 'group settings toggle must have 3 tokens');
    CheckEquals('gset', aParts[0], 'route prefix (toggle)');
    CheckEquals('1', aParts[2], 'on token (Ord form, not FPC BoolToStr)');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdGroupSettings(-1001149179557, False));
  try
    CheckEquals('0', aParts[2], 'off token');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.GroupSettingsJoinRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdGroupSettingsJoin(-1001149179557, True));
  try
    CheckEquals(4, aParts.Count, 'join toggle route must have 4 tokens');
    CheckEquals('gset', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('1', aParts[2], 'on token (Ord form, not FPC BoolToStr)');
    CheckEquals('jn', aParts[3], 'new-members flag selector');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdGroupSettingsJoin(-1001149179557, False));
  try
    CheckEquals('0', aParts[2], 'off token');
    CheckEquals('jn', aParts[3], 'new-members flag selector (off)');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.JoinSpamRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdJoinSpam(-1001149179557, 8863364797));
  try
    CheckEquals(3, aParts.Count, 'join spam route must have 3 tokens');
    CheckEquals('jspam', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('8863364797', aParts[2], 'joined user id token');
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramRoutes.RightsHideRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdRightsHide(-1001149179557));
  try
    CheckEquals(3, aParts.Count, 'rights hide route must have 3 tokens');
    CheckEquals('rights', aParts[0], 'route prefix');
    CheckEquals('hide', aParts[1], 'hide marker');
    CheckEquals('-1001149179557', aParts[2], 'chat id token');
  finally
    aParts.Free;
  end;
  { The widest chat id stays under the 64-byte callback limit of Telegram }
  CheckTrue(Length(RouteCmdRightsHide(-1001149179557))<=64, 'route must fit the 64-byte callback limit');
end;

procedure TTestTelegramRoutes.SettingsBackRouteFormat;
begin
  CheckEquals('setb', RouteCmdSettingsBack);
end;

procedure TTestTelegramRoutes.MessageUrlForPublicChat;
var
  Json: TJSONObject;
  Chat: TTelegramChatObj;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('id', Int64(-1001149179557));
    Json.Add('username', 'Delphi_Lazarus');
    Json.Add('type', 'supergroup');
    Chat:=TTelegramChatObj.Create(Json);
    try
      CheckEquals('https://t.me/Delphi_Lazarus/', BuildMsgUrl(Chat));
      CheckEquals('https://t.me/Delphi_Lazarus/456119', BuildMsgUrl(Chat, 456119));
    finally
      Chat.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramRoutes.MessageUrlForPrivateChat;
var
  Json: TJSONObject;
  Chat: TTelegramChatObj;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('id', Int64(-1001234567890));
    Json.Add('username', '');
    Json.Add('type', 'supergroup');
    Chat:=TTelegramChatObj.Create(Json);
    try
      CheckEquals('https://t.me/c/1234567890/777', BuildMsgUrl(Chat, 777));
      CheckEquals('https://t.me/c/1234567890/', BuildMsgUrl(Chat));
    finally
      Chat.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramRoutes.MessageUrlForUnresolvableChat;
var
  Json: TJSONObject;
  Chat: TTelegramChatObj;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('id', 123);
    Json.Add('username', '');
    Json.Add('type', 'group');
    Chat:=TTelegramChatObj.Create(Json);
    try
      CheckEquals('https://t.me/', BuildMsgUrl(Chat, 1));
    finally
      Chat.Free;
    end;
  finally
    Json.Free;
  end;
end;

initialization
  RegisterTest(TTestTelegramRoutes);

end.
