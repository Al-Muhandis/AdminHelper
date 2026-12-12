unit test.telegram_forward;
{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, fpjson, fpcunit, testutils, testregistry,
  tgtypes, telegram_cmn;

type
  { The forwarded spam report: the identity read out of the forward origin,
    the routes carrying it to the callback and the clipping of the quoted
    text the verdict trains the filter on }
  TTestTelegramForward = class(TTestCase)
  private
    function SplitRoute(const aRoute: String): TStringList;
    function ForwardChatJSON: TJSONObject;
    function ForwardUserJSON: TJSONObject;
    function ChatJSON: TJSONObject;
    function PhotoJSON: TJSONArray;
    function MakeMessage(aJSON: TJSONObject): TTelegramMessageObj;
  published
    procedure IdentityFromChatOrigin;
    procedure IdentityFromUserOrigin;
    procedure IdentityFromChatOriginWithoutAuthor;
    procedure IdentityAbsentForPlainMessage;
    procedure IdentityHasTextFollowsCaption;
    procedure SpamRouteFormat;
    procedure UndoRouteFormat;
    procedure ClipKeepsShortText;
    procedure ClipKeepsExactLimit;
    procedure ClipTrimsCyrillicOnCodepoint;
    procedure ClipTrimsEmojiOnCodepoint;
  end;

implementation

{ True when the whole string parses as UTF-8 sequences ending exactly on a
  boundary: the clip must never leave a half of a multi-byte character }
function ValidUTF8(const S: String): Boolean;
var
  aSeq, i, j: Integer;
  b: Byte;
begin
  Result:=False;
  i:=1;
  while i<=Length(S) do
  begin
    b:=Ord(S[i]);
    if b<$80 then
      aSeq:=1
    else
      if (b and $E0)=$C0 then
        aSeq:=2
      else
        if (b and $F0)=$E0 then
          aSeq:=3
        else
          if (b and $F8)=$F0 then
            aSeq:=4
          else
            Exit;
    if i+aSeq-1>Length(S) then
      Exit;
    for j:=i+1 to i+aSeq-1 do
      if (Ord(S[j]) and $C0)<>$80 then
        Exit;
    Inc(i, aSeq);
  end;
  Result:=True;
end;

function TTestTelegramForward.SplitRoute(const aRoute: String): TStringList;
begin
  Result:=TStringList.Create;
  Result.StrictDelimiter:=True;
  Result.Delimiter:=' ';
  Result.DelimitedText:=aRoute;
end;

function TTestTelegramForward.ForwardChatJSON: TJSONObject;
begin
  Result:=TJSONObject.Create;
  Result.Add('id', Int64(-1001149179557));
  Result.Add('title', 'Spam Watch');
  Result.Add('type', 'supergroup');
end;

function TTestTelegramForward.ForwardUserJSON: TJSONObject;
begin
  Result:=TJSONObject.Create;
  Result.Add('id', Int64(8863364797));
  Result.Add('first_name', 'Fwd Author');
  Result.Add('is_bot', False);
end;

function TTestTelegramForward.ChatJSON: TJSONObject;
begin
  Result:=TJSONObject.Create;
  Result.Add('id', Int64(998877));
  Result.Add('first_name', 'Reporter');
  Result.Add('type', 'private');
end;

function TTestTelegramForward.PhotoJSON: TJSONArray;
var
  aPhoto: TJSONObject;
begin
  Result:=TJSONArray.Create;
  aPhoto:=TJSONObject.Create;
  aPhoto.Add('file_id', 'photo-file-id');
  aPhoto.Add('width', 1);
  aPhoto.Add('height', 1);
  Result.Add(aPhoto);
end;

function TTestTelegramForward.MakeMessage(aJSON: TJSONObject): TTelegramMessageObj;
begin
  Result:=TTelegramMessageObj.Create(aJSON);
end;

procedure TTestTelegramForward.IdentityFromChatOrigin;
var
  Json: TJSONObject;
  aChat, aUser: Int64;
  aHasText: Boolean;
  aMsg: TTelegramMessageObj;
  aMsgID: Integer;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('message_id', 10);
    Json.Add('date', 1700000000);
    Json.Add('chat', ChatJSON);
    Json.Add('text', 'Buy crypto now');
    Json.Add('forward_from_chat', ForwardChatJSON);
    Json.Add('forward_from_message_id', 777);
    aMsg:=MakeMessage(Json);
    try
      AssertTrue('chat origin must be recognized',
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aHasText));
      CheckEquals(Int64(-1001149179557), aChat, 'chat id');
      CheckEquals(777, aMsgID, 'message id');
      CheckEquals(0, aUser, 'chat origin without the author has no user');
      AssertTrue('text must be reported as trainable', aHasText);
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.IdentityFromUserOrigin;
var
  Json: TJSONObject;
  aChat, aUser: Int64;
  aHasText: Boolean;
  aMsg: TTelegramMessageObj;
  aMsgID: Integer;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('message_id', 11);
    Json.Add('date', 1700000000);
    Json.Add('chat', ChatJSON);
    Json.Add('text', 'Buy crypto now');
    Json.Add('forward_from', ForwardUserJSON);
    aMsg:=MakeMessage(Json);
    try
      AssertTrue('user origin must be recognized',
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aHasText));
      CheckEquals(0, aChat, 'user origin carries no source chat');
      CheckEquals(0, aMsgID, 'user origin carries no source message');
      CheckEquals(Int64(8863364797), aUser, 'author id');
      AssertTrue('text must be reported as trainable', aHasText);
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.IdentityFromChatOriginWithoutAuthor;
var
  Json: TJSONObject;
  aChat, aUser: Int64;
  aHasText: Boolean;
  aMsg: TTelegramMessageObj;
  aMsgID: Integer;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('message_id', 12);
    Json.Add('date', 1700000000);
    Json.Add('chat', ChatJSON);
    Json.Add('forward_from_chat', ForwardChatJSON);
    Json.Add('forward_from_message_id', 778);
    Json.Add('photo', PhotoJSON);
    aMsg:=MakeMessage(Json);
    try
      AssertTrue('chat origin must be recognized',
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aHasText));
      CheckEquals(Int64(-1001149179557), aChat, 'chat id');
      CheckEquals(778, aMsgID, 'message id');
      CheckEquals(0, aUser, 'anonymous post carries no author');
      AssertFalse('a photo without a caption trains nothing', aHasText);
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.IdentityAbsentForPlainMessage;
var
  Json: TJSONObject;
  aChat, aUser: Int64;
  aHasText: Boolean;
  aMsg: TTelegramMessageObj;
  aMsgID: Integer;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('message_id', 13);
    Json.Add('date', 1700000000);
    Json.Add('chat', ChatJSON);
    Json.Add('text', 'just a message');
    aMsg:=MakeMessage(Json);
    try
      AssertFalse('a message without the forward origin is not a report',
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aHasText));
      CheckEquals(0, aChat, 'chat id must stay zeroed');
      CheckEquals(0, aMsgID, 'message id must stay zeroed');
      CheckEquals(0, aUser, 'user id must stay zeroed');
      AssertTrue('the trainable text is reported whatever the origin is', aHasText);
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.IdentityHasTextFollowsCaption;
var
  Json: TJSONObject;
  aChat, aUser: Int64;
  aHasText: Boolean;
  aMsg: TTelegramMessageObj;
  aMsgID: Integer;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('message_id', 14);
    Json.Add('date', 1700000000);
    Json.Add('chat', ChatJSON);
    Json.Add('caption', 'sale caption');
    Json.Add('forward_from', ForwardUserJSON);
    Json.Add('photo', PhotoJSON);
    aMsg:=MakeMessage(Json);
    try
      AssertTrue('user origin must be recognized',
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aHasText));
      AssertTrue('a caption is trainable content', aHasText);
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.SpamRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdForwardSpam(-1001149179557, 777, 8863364797, True, True));
  try
    CheckEquals(6, aParts.Count, 'text route must have 6 tokens');
    CheckEquals('fspam', aParts[0], 'route prefix');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('777', aParts[2], 'message id token');
    CheckEquals('8863364797', aParts[3], 'author id token');
    CheckEquals('1', aParts[4], 'verdict token (Ord form, not FPC BoolToStr)');
    CheckEquals('t', aParts[5], 'trainable text marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdForwardSpam(0, 0, 8863364797, False, False));
  try
    CheckEquals(5, aParts.Count, 'media route must have 5 tokens');
    CheckEquals('0', aParts[4], 'verdict token (ham)');
    AssertTrue('no text marker must be present', aParts.IndexOf('t')=-1);
  finally
    aParts.Free;
  end;
end;

procedure TTestTelegramForward.UndoRouteFormat;
var
  aParts: TStringList;
begin
  aParts:=SplitRoute(RouteCmdForwardUndo(8863364797, True));
  try
    CheckEquals(5, aParts.Count, 'undo confirmation route must have 5 tokens');
    CheckEquals('fspam', aParts[0], 'route prefix');
    CheckEquals('0', aParts[1], 'no chat behind the mark');
    CheckEquals('0', aParts[2], 'no message behind the mark');
    CheckEquals('8863364797', aParts[3], 'author id token');
    CheckEquals('rc', aParts[4], 'confirmation marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdForwardUndo(8863364797, False));
  try
    CheckEquals('r', aParts[4], 'rollback marker');
  finally
    aParts.Free;
  end;
  { The rollback marker must never be mistaken for the verdict token }
  AssertTrue('rollback and verdict routes must differ',
    RouteCmdForwardUndo(42, False)<>RouteCmdForwardSpam(0, 0, 42, True, False));
  AssertTrue('confirmation and verdict routes must differ',
    RouteCmdForwardUndo(42, True)<>RouteCmdForwardSpam(0, 0, 42, False, False));
end;

procedure TTestTelegramForward.ClipKeepsShortText;
begin
  CheckEquals('hello', ClipForwardText('hello'));
  CheckEquals('', ClipForwardText(''));
end;

procedure TTestTelegramForward.ClipKeepsExactLimit;
var
  aText: String;
begin
  { 4000 one-byte characters sit exactly on the limit and must survive }
  aText:=StringOfChar('a', 4000);
  CheckEquals(aText, ClipForwardText(aText));
end;

procedure TTestTelegramForward.ClipTrimsCyrillicOnCodepoint;
var
  aClipped, aCyr, aLong: String;
begin
  { 3000 two-byte letters take 6000 bytes: the clip must step back onto a
    boundary and keep whole characters only; U+0430 encodes as D0 B0 }
  aCyr:=#$D0#$B0;
  aLong:=DupeString(aCyr, 3000);
  aClipped:=ClipForwardText(aLong);
  AssertTrue('clipped text must stay within the telegram limit', Length(aClipped)<=4000);
  AssertTrue('clipped text must stay valid UTF-8', ValidUTF8(aClipped));
  AssertTrue('clipped text must keep whole two-byte characters', Length(aClipped) mod 2=0);
end;

procedure TTestTelegramForward.ClipTrimsEmojiOnCodepoint;
var
  aClipped, aEmoji, aLong: String;
begin
  { U+1F916 encodes as F0 9F A4 96: a cut through the middle would fail the
    API call, so the clip must keep whole four-byte emojis only }
  aEmoji:=#$F0#$9F#$A4#$96;
  aLong:=DupeString(aEmoji, 1200);
  aClipped:=ClipForwardText(aLong);
  AssertTrue('clipped text must stay within the telegram limit', Length(aClipped)<=4000);
  AssertTrue('clipped text must stay valid UTF-8', ValidUTF8(aClipped));
  AssertTrue('clipped text must keep whole four-byte emojis', Length(aClipped) mod 4=0);
end;

initialization
  RegisterTest(TTestTelegramForward);

end.
