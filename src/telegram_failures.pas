unit telegram_failures;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, DateUtils
  ;

type
  { What a failed bot call means to the moderators }
  TNotifyCause = (
    { The call succeeded or was never made: nothing to report }
    nrNone,
    { "not enough rights to restrict/unrestrict chat member": the bot's
      admin rights lack the member restriction permission }
    nrNoRestrict,
    { "message can't be deleted" on a message within the deletion window:
      the bot's admin rights lack the message deletion permission }
    nrNoDelete,
    { "message can't be deleted" on a message past the window: Telegram
      refuses the deletion regardless of the rights }
    nrDeleteTooOld,
    { "chat not found": the chat is gone or the bot is no longer in it }
    nrChatGone,
    { Anything else: rate limits, network failures, unknown texts }
    nrOther
  );

  { Everything a single action turn failed with: a spam verdict deletes the
    message and bans its author, and either call can fail on its own }
  TNotifyCauses = set of TNotifyCause;

  { The bot call the classification runs for: the same error text means
    different things per call }
  TBotAction = (baBan, baDelete, baGetChat);

const
  { Telegram deletes a message only while it was sent less than 48 hours ago }
  _DeleteAgeLimitHours = 48;

{ The stable identifier for the log lines: the cause rides in them as
  "cause=nrNoRestrict" }
function NotifyCauseName(aCause: TNotifyCause): String;

{ Classifies a failed call from the error text the fp-telegram wrapper left
  in LastErrorDescription. aTargetUnix is the Unix time of the message the
  call targeted - the date the update carries, or the complaint row's
  creation time where Telegram names no date; 0 skips the age test and reads
  the refusal as the missing permission. aNowUnix pins "now" for the tests;
  0 means the current time. The texts are matched case-insensitively }
function ClassifyActionFailure(aAction: TBotAction; const aErrorDescription: String;
  aTargetUnix: Int64 = 0; aNowUnix: Int64 = 0): TNotifyCause;

implementation

const
  _ErrNoRestrict = 'not enough rights to restrict';
  _ErrNoDelete = 'message can''t be deleted';
  _ErrChatNotFound = 'chat not found';

function NotifyCauseName(aCause: TNotifyCause): String;
begin
  case aCause of
    nrNoRestrict:   Result:='nrNoRestrict';
    nrNoDelete:     Result:='nrNoDelete';
    nrDeleteTooOld: Result:='nrDeleteTooOld';
    nrChatGone:     Result:='nrChatGone';
    nrOther:        Result:='nrOther';
  else
    Result:='nrNone';
  end;
end;

function ClassifyActionFailure(aAction: TBotAction; const aErrorDescription: String;
  aTargetUnix: Int64; aNowUnix: Int64): TNotifyCause;

  function PastDeletionWindow: Boolean;
  begin
    if aNowUnix=0 then
      aNowUnix:=DateTimeToUnix(Now, False);
    Result:=(aNowUnix-aTargetUnix)>=_DeleteAgeLimitHours*3600;
  end;

begin
  Result:=nrOther;
  if ContainsText(aErrorDescription, _ErrChatNotFound) then
    Exit(nrChatGone);
  case aAction of
    baBan:
      if ContainsText(aErrorDescription, _ErrNoRestrict) then
        Result:=nrNoRestrict;
    baDelete:
      { Telegram reports the expired message and the missing permission with
        the same text: the age of the target message tells them apart }
      if ContainsText(aErrorDescription, _ErrNoDelete) then
        if (aTargetUnix<>0) and PastDeletionWindow then
          Result:=nrDeleteTooOld
        else
          Result:=nrNoDelete;
  end;
end;

end.
