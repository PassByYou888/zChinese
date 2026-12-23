unit ZCDemo.HostForm;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls;

type

  { TZCDemoHostForm }

  TZCDemoHostForm = class(TForm)
    BtnPrimary: TButton;
    BtnSecondary: TButton;
    BtnTertiary: TButton;
    CheckOption: TCheckBox;
    EditInput: TEdit;
    LblFooter: TLabel;
    LblOutput3: TLabel;
    LblOutput2: TLabel;
    LblOutput1: TLabel;
    LblInput: TLabel;
    LblSubTitle: TLabel;
    LblTitle: TLabel;
    MemoOutput3: TMemo;
    MemoOutput2: TMemo;
    MemoOutput1: TMemo;
    MemoInput: TMemo;
  private

  public

  end;

var
  ZCDemoHostForm: TZCDemoHostForm;

implementation

{$R *.lfm}

end.

