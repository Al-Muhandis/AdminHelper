unit test.telegram_forward;
{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, fpjson, fpcunit, testutils, testregistry,
  tgtypes, telegram_cmn;

type
  { The forwarded spam report: the identity read out of the forward origin,
    the content key the claims and verdicts are stored under, the routes
    carrying both to the callback and the clipping of the quoted text the
    verdict trains the filter on }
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
    procedure IdentityKeysMediaWithoutText;
    procedure IdentityAbsentForPlainMessage;
    procedure IdentityHasTextFollowsCaption;
    procedure ChatKeyFormat;
    procedure ContentHashIsStable;
    procedure ContentHashFoldsAsciiCaseAndTrims;
    procedure ContentHashKeysMediaByTextAbsence;
    procedure ContentHashEmptyWithoutContent;
    procedure SpamRouteFormat;
    procedure UndoRouteFormat;
    procedure RoutesFitCallbackLimit;
    procedure ClaimInfoRoute;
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

{ The content key of a user origin: 16 uppercase hex digits }
function IsHexKey(const aKey: String): Boolean;
var
  c: Char;
begin
  Result:=Length(aKey)=16;
  if not Result then
    Exit;
  for c in aKey do
    if not (c in ['0'..'9', 'A'..'F']) then
      Exit(False);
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
  aKey: String;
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
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aKey, aHasText));
      CheckEquals(Int64(-1001149179557), aChat, 'chat id');
      CheckEquals(777, aMsgID, 'message id');
      CheckEquals(0, aUser, 'chat origin without the author has no user');
      { A chat origin is keyed by the source post, which the identity
        already names: no hash rides along }
      CheckEquals('', aKey, 'chat origin carries no content hash');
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
  aKey: String;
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
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aKey, aHasText));
      CheckEquals(0, aChat, 'user origin carries no source chat');
      CheckEquals(0, aMsgID, 'user origin carries no source message');
      CheckEquals(Int64(8863364797), aUser, 'author id');
      AssertTrue('a user origin must be keyed by a 16-digit hash', IsHexKey(aKey));
      CheckEquals(ForwardContentHash('Buy crypto now', ''), aKey, 'the key is the content hash');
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
  aKey: String;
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
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aKey, aHasText));
      CheckEquals(Int64(-1001149179557), aChat, 'chat id');
      CheckEquals(778, aMsgID, 'message id');
      CheckEquals(0, aUser, 'anonymous post carries no author');
      CheckEquals('', aKey, 'chat origin carries no content hash');
      AssertFalse('a photo without a caption trains nothing', aHasText);
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.IdentityKeysMediaWithoutText;
var
  Json: TJSONObject;
  aChat, aUser: Int64;
  aHasText: Boolean;
  aKey: String;
  aMsg: TTelegramMessageObj;
  aMsgID: Integer;
begin
  Json:=TJSONObject.Create;
  try
    Json.Add('message_id', 15);
    Json.Add('date', 1700000000);
    Json.Add('chat', ChatJSON);
    Json.Add('forward_from', ForwardUserJSON);
    Json.Add('photo', PhotoJSON);
    aMsg:=MakeMessage(Json);
    try
      AssertTrue('user origin must be recognized',
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aKey, aHasText));
      AssertFalse('a photo without a caption trains nothing', aHasText);
      { Without text the media file id keys the content: the same picture
        forwarded twice is still one content }
      AssertTrue('media without text must still be keyed', IsHexKey(aKey));
      CheckEquals(ForwardContentHash('', 'photo-file-id'), aKey, 'the key is the media hash');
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
  aKey: String;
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
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aKey, aHasText));
      CheckEquals(0, aChat, 'chat id must stay zeroed');
      CheckEquals(0, aMsgID, 'message id must stay zeroed');
      CheckEquals(0, aUser, 'user id must stay zeroed');
      CheckEquals('', aKey, 'a plain message gets no content key');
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
  aKey: String;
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
        ForwardReportIdentity(aMsg, aChat, aUser, aMsgID, aKey, aHasText));
      AssertTrue('a caption is trainable content', aHasText);
      CheckEquals(ForwardContentHash('sale caption', 'photo-file-id'), aKey,
        'a caption keys the content, not the media under it');
    finally
      aMsg.Free;
    end;
  finally
    Json.Free;
  end;
end;

procedure TTestTelegramForward.ChatKeyFormat;
begin
  CheckEquals('c-1001149179557m456119', ForwardChatKey(-1001149179557, 456119), 'source post key');
  CheckEquals('c0m0', ForwardChatKey(0, 0), 'zeroed identity');
  AssertTrue('another post of the same chat is another key',
    ForwardChatKey(-1001149179557, 456119)<>ForwardChatKey(-1001149179557, 456120));
  AssertTrue('the same post of another chat is another key',
    ForwardChatKey(-1001149179557, 456119)<>ForwardChatKey(-1001149179558, 456119));
end;

procedure TTestTelegramForward.ContentHashIsStable;
begin
  CheckEquals(16, Length(ForwardContentHash('Buy crypto now', '')), 'the hash is 16 digits');
  AssertTrue('the hash is uppercase hex', IsHexKey(ForwardContentHash('Buy crypto now', '')));
  CheckEquals(ForwardContentHash('Buy crypto now', ''), ForwardContentHash('Buy crypto now', ''),
    'the same content must give the same key');
  AssertTrue('another content must give another key',
    ForwardContentHash('Buy crypto now', '')<>ForwardContentHash('Buy crypto today', ''));
  { The same words over different media are one content: the text outranks
    the media }
  CheckEquals(ForwardContentHash('sale', 'photo-a'), ForwardContentHash('sale', 'photo-b'),
    'text must outrank media');
end;

procedure TTestTelegramForward.ContentHashFoldsAsciiCaseAndTrims;
begin
  CheckEquals(ForwardContentHash('Buy CRYPTO Now', ''), ForwardContentHash('buy crypto now', ''),
    'ASCII case must not split one content');
  CheckEquals(ForwardContentHash('  buy crypto now  ', ''), ForwardContentHash('buy crypto now', ''),
    'surrounding spaces must not split one content');
  AssertTrue('inner whitespace still tells contents apart',
    ForwardContentHash('buy  crypto', '')<>ForwardContentHash('buy crypto', ''));
end;

procedure TTestTelegramForward.ContentHashKeysMediaByTextAbsence;
begin
  AssertTrue('a media key is a 16-digit hash too', IsHexKey(ForwardContentHash('', 'photo-file-id')));
  AssertTrue('another media is another key',
    ForwardContentHash('', 'photo-a')<>ForwardContentHash('', 'photo-b'));
  AssertTrue('a media and the same words as text are different contents',
    ForwardContentHash('', 'abc')<>ForwardContentHash('abc', ''));
end;

procedure TTestTelegramForward.ContentHashEmptyWithoutContent;
begin
  CheckEquals('', ForwardContentHash('', ''), 'nothing to key by');
  CheckEquals('', ForwardContentHash('   ', ''), 'blank text is no content');
end;

procedure TTestTelegramForward.SpamRouteFormat;
var
  aKey: String;
  aParts: TStringList;
begin
  aKey:=ForwardContentHash('Buy crypto now', '');
  { A user origin rides its content hash: chat and message are zeroed }
  aParts:=SplitRoute(RouteCmdForwardSpam(0, 0, 8863364797, True, aKey, True));
  try
    CheckEquals(7, aParts.Count, 'user-origin text route must have 7 tokens');
    CheckEquals('fspam', aParts[0], 'route prefix');
    CheckEquals('0', aParts[1], 'no source chat behind a user origin');
    CheckEquals('0', aParts[2], 'no source message behind a user origin');
    CheckEquals('8863364797', aParts[3], 'author id token');
    CheckEquals('1', aParts[4], 'verdict token (Ord form, not FPC BoolToStr)');
    CheckEquals(aKey, aParts[5], 'content key token');
    CheckEquals('t', aParts[6], 'trainable text marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdForwardSpam(0, 0, 8863364797, False, aKey, False));
  try
    CheckEquals(6, aParts.Count, 'a media route carries no text marker');
    CheckEquals('0', aParts[4], 'verdict token (ham)');
    CheckEquals(aKey, aParts[5], 'content key token (ham)');
  finally
    aParts.Free;
  end;
  { A chat origin is keyed by its identity: the key token is a dash }
  aParts:=SplitRoute(RouteCmdForwardSpam(-1001149179557, 777, 0, True, '', False));
  try
    CheckEquals(6, aParts.Count, 'chat-origin route must have 6 tokens');
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('777', aParts[2], 'message id token');
    CheckEquals('0', aParts[3], 'author id token (anonymous)');
    CheckEquals('-', aParts[5], 'no key behind a chat origin');
  finally
    aParts.Free;
  end;
  { A chat origin drops the key even when one is passed: the handler derives
    it from the identity, and the widest route only fits the callback limit
    without it }
  aParts:=SplitRoute(RouteCmdForwardSpam(-1001149179557, 777, 42, True, aKey, True));
  try
    CheckEquals('-', aParts[5], 'a chat origin must not carry a key');
  finally
    aParts.Free;
  end;
  AssertTrue('spam and ham routes must differ',
    RouteCmdForwardSpam(0, 0, 42, True, aKey, True)<>RouteCmdForwardSpam(0, 0, 42, False, aKey, True));
end;

procedure TTestTelegramForward.UndoRouteFormat;
var
  aKey: String;
  aParts: TStringList;
begin
  aKey:=ForwardContentHash('Buy crypto now', '');
  aParts:=SplitRoute(RouteCmdForwardUndo(0, 0, 8863364797, True, aKey, True));
  try
    CheckEquals(7, aParts.Count, 'undo confirmation route must have 7 tokens');
    CheckEquals('fspam', aParts[0], 'route prefix');
    CheckEquals('0', aParts[1], 'no chat behind a user origin');
    CheckEquals('0', aParts[2], 'no message behind a user origin');
    CheckEquals('8863364797', aParts[3], 'author id token');
    CheckEquals('rc', aParts[4], 'confirmation marker');
    CheckEquals(aKey, aParts[5], 'the undo repeats the key of its card');
    CheckEquals('t', aParts[6], 'trainable text marker');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdForwardUndo(0, 0, 8863364797, False, aKey, False));
  try
    CheckEquals(6, aParts.Count, 'no text marker without text');
    CheckEquals('r', aParts[4], 'rollback marker');
    CheckEquals(aKey, aParts[5], 'the undo repeats the key of its card (rollback)');
  finally
    aParts.Free;
  end;
  aParts:=SplitRoute(RouteCmdForwardUndo(-1001149179557, 777, 42, False, aKey, True));
  try
    CheckEquals('-1001149179557', aParts[1], 'chat id token');
    CheckEquals('777', aParts[2], 'message id token');
    CheckEquals('-', aParts[5], 'a chat origin drops the key it is given');
  finally
    aParts.Free;
  end;
  { The rollback markers must never be mistaken for the verdict tokens }
  AssertTrue('undo and verdict routes must differ',
    RouteCmdForwardUndo(0, 0, 42, False, aKey, False)<>RouteCmdForwardSpam(0, 0, 42, False, aKey, False));
  AssertTrue('undo confirmation and verdict routes must differ',
    RouteCmdForwardUndo(0, 0, 42, True, aKey, False)<>RouteCmdForwardSpam(0, 0, 42, True, aKey, False));
end;

procedure TTestTelegramForward.RoutesFitCallbackLimit;
const
  { Telegram accepts 1-64 bytes of callback data }
  _CallbackLimit=64;
  aLongKey='0123456789ABCDEF';
var
  aRoute: String;
begin
  { The widest route: a long chat id, the largest message id and user id and
    the text marker. The key a chat origin is given never rides along - it
    would make 68 bytes - the handler derives it from the identity }
  aRoute:=RouteCmdForwardSpam(-100123456789012, High(Integer), 9999999999999, True, aLongKey, True);
  AssertTrue('verdict route must fit the callback limit: '+IntToStr(Length(aRoute)),
    Length(aRoute)<=_CallbackLimit);
  aRoute:=RouteCmdForwardUndo(-100123456789012, High(Integer), 9999999999999, True, aLongKey, True);
  AssertTrue('undo route must fit the callback limit: '+IntToStr(Length(aRoute)),
    Length(aRoute)<=_CallbackLimit);
  { The widest route that does carry a key: a user origin has no source post
    to derive one from }
  aRoute:=RouteCmdForwardSpam(0, 0, 9999999999999, True, aLongKey, True);
  AssertTrue('a user origin must keep its key', aRoute.EndsWith(aLongKey+' '+_dtTxt));
  AssertTrue('user-origin verdict route must fit the callback limit: '+IntToStr(Length(aRoute)),
    Length(aRoute)<=_CallbackLimit);
  aRoute:=RouteCmdForwardUndo(0, 0, 9999999999999, True, aLongKey, True);
  AssertTrue('the undo must repeat the key of its card', aRoute.EndsWith(aLongKey+' '+_dtTxt));
  AssertTrue('user-origin undo route must fit the callback limit: '+IntToStr(Length(aRoute)),
    Length(aRoute)<=_CallbackLimit);
end;

procedure TTestTelegramForward.ClaimInfoRoute;
begin
  CheckEquals('m FrwrdClm', RouteMsgForwardClaim, 'the pressed claim button repeats the answer');
end;

procedure TTestTelegramForward.ClipKeepsShortText;
begin
  CheckEquals('hello', ClipForwardText('hello'), 'short text survives');
  CheckEquals('', ClipForwardText(''), 'empty text survives');
end;

procedure TTestTelegramForward.ClipKeepsExactLimit;
var
  aText: String;
begin
  { 4000 one-byte characters sit exactly on the limit and must survive }
  aText:=StringOfChar('a', 4000);
  CheckEquals(aText, ClipForwardText(aText), 'text on the limit survives');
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
