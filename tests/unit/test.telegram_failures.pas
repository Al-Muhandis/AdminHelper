unit test.telegram_failures;
{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry,
  telegram_failures
  ;

type
  TTestTelegramFailures = class(TTestCase)
  published
    procedure BanRightsErrorClassifiedAsNoRestrict;
    procedure DeleteRightsErrorOnFreshMessage;
    procedure DeleteErrorPastTheWindowIsTooOld;
    procedure DeleteErrorAtTheWindowBoundaryIsTooOld;
    procedure DeleteErrorWithoutAgeReadsAsNoDelete;
    procedure ChatNotFoundClassifiedAlikeForEveryAction;
    procedure UnknownTextsStayOther;
    procedure CauseNamesAreStable;
  end;

implementation

const
  { A pinned "now" for the age tests }
  _Now: Int64 = 1000000000;
  _Hour: Int64 = 3600;

procedure TTestTelegramFailures.BanRightsErrorClassifiedAsNoRestrict;
begin
  AssertEquals('restrict rights refusal',
    Ord(nrNoRestrict),
    Ord(ClassifyActionFailure(baBan, 'Bad Request: not enough rights to restrict/unrestrict chat member')));
  { The texts are matched case-insensitively }
  AssertEquals('lowercase refusal',
    Ord(nrNoRestrict),
    Ord(ClassifyActionFailure(baBan, 'Not Enough Rights To Restrict/Unrestrict Chat Member')));
end;

procedure TTestTelegramFailures.DeleteRightsErrorOnFreshMessage;
begin
  { 47 hours: inside the window, so the refusal is the missing permission }
  AssertEquals('fresh message refusal',
    Ord(nrNoDelete),
    Ord(ClassifyActionFailure(baDelete, 'Bad Request: message can''t be deleted', _Now-47*_Hour, _Now)));
end;

procedure TTestTelegramFailures.DeleteErrorPastTheWindowIsTooOld;
begin
  AssertEquals('49 hours old',
    Ord(nrDeleteTooOld),
    Ord(ClassifyActionFailure(baDelete, 'Bad Request: message can''t be deleted', _Now-49*_Hour, _Now)));
end;

procedure TTestTelegramFailures.DeleteErrorAtTheWindowBoundaryIsTooOld;
begin
  { Telegram deletes a message only while it was sent less than 48 hours ago:
    exactly at the limit is already past }
  AssertEquals('exactly 48 hours old',
    Ord(nrDeleteTooOld),
    Ord(ClassifyActionFailure(baDelete, 'Bad Request: message can''t be deleted', _Now-48*_Hour, _Now)));
end;

procedure TTestTelegramFailures.DeleteErrorWithoutAgeReadsAsNoDelete;
begin
  { Without a target time the age cannot be tested: the missing permission
    is the safer reading, it is the one worth a notice }
  AssertEquals('unknown age',
    Ord(nrNoDelete),
    Ord(ClassifyActionFailure(baDelete, 'Bad Request: message can''t be deleted')));
end;

procedure TTestTelegramFailures.ChatNotFoundClassifiedAlikeForEveryAction;
var
  aAction: TBotAction;
begin
  for aAction in TBotAction do
    AssertEquals('chat gone for action '+IntToStr(Ord(aAction)),
      Ord(nrChatGone),
      Ord(ClassifyActionFailure(aAction, 'Bad Request: chat not found')));
end;

procedure TTestTelegramFailures.UnknownTextsStayOther;
begin
  AssertEquals('ban with foreign text',
    Ord(nrOther),
    Ord(ClassifyActionFailure(baBan, 'Bad Request: BOT_BLOCKED')));
  AssertEquals('delete with foreign text',
    Ord(nrOther),
    Ord(ClassifyActionFailure(baDelete, 'Bad Request: message is not modified')));
  AssertEquals('getChat with foreign text',
    Ord(nrOther),
    Ord(ClassifyActionFailure(baGetChat, 'Bad Request: whoops')));
  AssertEquals('empty text',
    Ord(nrOther),
    Ord(ClassifyActionFailure(baBan, EmptyStr)));
end;

procedure TTestTelegramFailures.CauseNamesAreStable;
begin
  { The names ride verbatim in the log lines, keep them literal }
  AssertEquals('none', 'nrNone', NotifyCauseName(nrNone));
  AssertEquals('no restrict', 'nrNoRestrict', NotifyCauseName(nrNoRestrict));
  AssertEquals('no delete', 'nrNoDelete', NotifyCauseName(nrNoDelete));
  AssertEquals('too old', 'nrDeleteTooOld', NotifyCauseName(nrDeleteTooOld));
  AssertEquals('chat gone', 'nrChatGone', NotifyCauseName(nrChatGone));
  AssertEquals('other', 'nrOther', NotifyCauseName(nrOther));
end;

initialization
  RegisterTest(TTestTelegramFailures);

end.
