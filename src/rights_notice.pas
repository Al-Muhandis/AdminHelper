unit rights_notice;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, tgsendertypes, telegram_failures
  ;

{ The Error record after a failed ban or delete: the library logs its own
  "Error request [method]" line without the chat, so nothing in the log ties
  the failure to the group it hit. This line sits right after the failed
  call and carries the chat, the target, the classified cause and - for the
  causes the classifier cannot name - the raw error text }
procedure LogActionFailure(aBot: TTelegramSender; aAction: TBotAction; aChat, aUser: Int64;
  aMessageID: Integer; aCause: TNotifyCause);

implementation

const
  _ActionNames: array[TBotAction] of String = ('Ban', 'Delete', 'GetChat');

procedure LogActionFailure(aBot: TTelegramSender; aAction: TBotAction; aChat, aUser: Int64;
  aMessageID: Integer; aCause: TNotifyCause);
begin
  aBot.Logger.Error(Format('%s failed: chat #%d, message #%d, user #%d, cause=%s%s',
    [_ActionNames[aAction], aChat, aMessageID, aUser, NotifyCauseName(aCause),
    IfThen(aCause=nrOther, ': '+aBot.LastErrorDescription, EmptyStr)]));
end;

end.
