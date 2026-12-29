{ The checks drive the same controls through the SDL event boundary. }
procedure TPortableJournal.SelfTest(AVerify: Boolean);
const
  SAMPLE: array[0..17] of Byte = ($43, $61, $66, $C3, $A9, $20, $C2, $B7, $20, $CE, $BB, $20, $E2, $80, $94, $20, $34, $32);
  SCALES: array[0..3] of Single = (2, 1.5, 1.25, 1);
var
  ID: TSDL_WindowID;
  Event: TSDL_Event;
  Text: UTF8String;
  OriginalFolder: String;
  R: TGuiRect;
  I: Integer;
  Broken: TFileStream;
  Rejected: Boolean;
  Started: UInt64;
  OldScaleX, OldScaleY: Single;

  procedure Check(AOK: Boolean; const AName: String);
  begin
    if NOT AOK then raise Exception.Create(AName);
    WriteLn('PASS: ', AName);
    Flush(Output);
  end;

  procedure Send(AType: TSDL_EventType);
  begin
    Event:=Default(TSDL_Event);
    Event.type_:=AType;
    Event.render.windowID:=ID;
    if AType = SDL_EVENT_KEY_DOWN then Event.key.key:=SDLK_AC_BACK;
    ProcessEvent(Event);
  end;

  procedure Click(X, Y: Single; ATouch: Boolean = False; ASwipe: Single = 0);
  var
    WX, WY: Single;
    W, H: Integer;
  begin
    if NOT SDL_RenderCoordinatesToWindow(FWindow.Renderer, X + FWindow.Host.ContentOffset.X, Y + FWindow.Host.ContentOffset.Y, @WX, @WY) then
      raise Exception.Create(String(SDL_GetError));
    Event:=Default(TSDL_Event);
    if ATouch then
    begin
      SDL_GetWindowSize(FWindow.Window, @W, @H);
      Event.type_:=SDL_EVENT_FINGER_DOWN;
      Event.tfinger.windowID:=ID;
      Event.tfinger.fingerID:=1;
      Event.tfinger.touchID:=32;
      Event.tfinger.x:=WX / W;
      Event.tfinger.y:=WY / H;
      FWindow.ProcessEvent(Event);
      if ASwipe <> 0 then
      begin
        if NOT SDL_RenderCoordinatesToWindow(FWindow.Renderer, X + FWindow.Host.ContentOffset.X,
          Y + ASwipe + FWindow.Host.ContentOffset.Y, @WX, @WY) then raise Exception.Create(String(SDL_GetError));
        Event.type_:=SDL_EVENT_FINGER_MOTION;
        Event.tfinger.dy:=WY / H - Event.tfinger.y;
        Event.tfinger.y:=WY / H;
        FWindow.ProcessEvent(Event);
      end;
      Event.type_:=SDL_EVENT_FINGER_UP;
    end
    else
    begin
      Event.type_:=SDL_EVENT_MOUSE_BUTTON_DOWN;
      Event.button.windowID:=ID;
      Event.button.button:=SDL_BUTTON_LEFT;
      Event.button.down:=True;
      Event.button.clicks:=1;
      Event.button.x:=WX;
      Event.button.y:=WY;
      FWindow.ProcessEvent(Event);
      Event.type_:=SDL_EVENT_MOUSE_BUTTON_UP;
      Event.button.down:=False;
    end;
    FWindow.ProcessEvent(Event);
  end;

begin
  ID:=SDL_GetWindowID(FWindow.Window);
  SetString(Text, PAnsiChar(@SAMPLE[0]), SizeOf(SAMPLE));
  Render;
  Check(Assigned(FAtlas) AND (FFonts.DefaultFont.CacheCount > 0), 'bundled illustrations and fonts render');
  if AVerify then
  begin
    Check((FIndex = 3) AND (UTF8String(FEditor.Text) = Text) AND NOT Dirty, 'Unicode journal and selected row survive restart');
    Exit;
  end;
  FWindow.Host.SafeInsets:=GuiBoxLTRB(17, 7, 29, 13);
  if NOT SDL_GetRenderScale(FWindow.Renderer, @OldScaleX, @OldScaleY) then raise Exception.Create(String(SDL_GetError));
  try
    for I:=Low(SCALES) to High(SCALES) do
    begin
      if NOT SDL_SetRenderScale(FWindow.Renderer, SCALES[I], SCALES[I]) then raise Exception.Create(String(SDL_GetError));
      FFonts.SetRasterScale(SCALES[I]);
      FWindow.Host.SyncViewport;
      Render;
      FList.SelectedIndex:=0;
      FList.ScrollY:=0;
      R:=FList.ItemRect(1);
      Click(R.Left + 32, R.Top + 10, True, -54);
      { At high pixel density and a low render scale the whole list may fit.
        A swipe still cancels the tap and stops at the actual scroll limit. }
      Check(FList.Visible AND (FIndex = 0) AND (Abs(FList.ScrollY - Min(54, FList.MaxScrollY)) < 1),
        'swipe respects the scroll limit without selecting a note');
      FList.ScrollY:=FList.ScrollY + FList.ItemRect(3).Top - FList.AbsoluteBounds.Top;
      R:=FList.ItemRect(3);
      Click(R.Left + R.Width / 2, R.Top + R.Height / 2);
      Check(FIndex = 3, 'mouse selects the visible row after scrolling');
      FList.SelectedIndex:=2;
      FList.ScrollY:=FList.ScrollY + FList.ItemRect(3).Top - FList.AbsoluteBounds.Top;
      R:=FList.ItemRect(3);
      Click(R.Left + R.Width / 2, R.Top + R.Height / 2, True);
      Check(FIndex = 3, Format('touch selects the same row at %d%%', [Round(SCALES[I] * 100)]));
    end;
  finally
    SDL_SetRenderScale(FWindow.Renderer, OldScaleX, OldScaleY);
    FFonts.SetRasterScale(EnsureRange(OldScaleX, 1, 4));
    FWindow.Host.SyncViewport;
  end;
  Render;
  R:=FEditor.AbsoluteBounds;
  Click(R.Left + 32, R.Top + 20);
  FEditor.SelectAll;
  Event:=Default(TSDL_Event);
  Event.type_:=SDL_EVENT_TEXT_INPUT;
  Event.text.windowID:=ID;
  Event.text.text:=PAnsiChar(Text);
  FWindow.ProcessEvent(Event);
  Check(Dirty AND (UTF8String(FEditor.Text) = Text), 'edit a Unicode note');
  FWindow.Host.SafeInsets:=GuiBoxLTRB(17, 7, 29, 13 + FHeight - 135);
  FWindow.Host.SyncViewport;
  Render;
  Check((FEditor.Bounds.Height >= 90) AND NOT FHeader.Visible AND NOT FList.Visible AND
    (FWindow.Host.Context.FocusedControl = FEditor), 'landscape keyboard leaves room to edit');
  FWindow.Host.SafeInsets:=GuiBoxLTRB(17, 7, 29, 13);
  FWindow.Host.SyncViewport;
  Render;
  Check(FHeader.Visible AND FList.Visible AND (UTF8String(FEditor.Text) = Text),
    'keyboard dismissal restores navigation and draft');
  Send(SDL_EVENT_KEY_DOWN);
  Check(NOT FWindow.CloseRequested AND NOT SDL_TextInputActive(FWindow.Window), 'Back dismisses the keyboard first');
  R:=FMenuButton.AbsoluteBounds;
  Click(R.Left + 18, R.Top + 18);
  Render;
  Check(FMenu.PopupOpen AND Assigned(FMenu.HitTestOverlay(GuiPoint(R.Left + 16, R.Top + R.Height + 8 + FMenu.PopupItemHeight * 1.5))), 'menu fits the safe area');
  Send(SDL_EVENT_KEY_DOWN);
  Check(NOT FMenu.PopupOpen AND NOT FWindow.CloseRequested, 'Back dismisses the popup');
  Click(R.Left + 18, R.Top + 18);
  Render;
  Click(R.Left + 16, R.Top + R.Height + 8 + FMenu.PopupItemHeight * 1.5);
  Render;
  Check(Assigned(FWindow.Host.Context.ModalControl), 'a menu command opens a modal dialog');
  Send(SDL_EVENT_KEY_DOWN);
  Check(NOT Assigned(FWindow.Host.Context.ModalControl) AND (UTF8String(FEditor.Text) = Text), 'dismissal preserves the draft');
  R:=FSaveButton.AbsoluteBounds;
  Click(R.Left + 32, R.Top + 20, True);
  Check(NOT Dirty AND FileExists(FFolder + JOURNAL_FILE), 'save through the touch action');
  OriginalFolder:=FFolder;
  FFolder:=OriginalFolder + 'background' + PathDelim;
  if NOT CreateDir(FFolder) then raise Exception.Create('Cannot create background save fixture');
  try
    Started:=SDL_GetTicks;
    FEditor.Text:='Pause between edits';
    Check((FSaveDeadline >= Started + 500) AND (FSaveDeadline <= SDL_GetTicks + 500), 'editing schedules a half-second pause');
    SaveIfDue(FSaveDeadline);
    Check(Dirty AND NOT FileExists(FFolder + JOURNAL_FILE), 'manual mode waits for the save action');
    AutoSave:=True;
    SaveIfDue(FSaveDeadline - 1);
    Check(Dirty AND NOT FileExists(FFolder + JOURNAL_FILE), 'autosave waits for the quiet period');
    SaveIfDue(FSaveDeadline);
    Check(NOT Dirty AND (FSaveDeadline = 0) AND (LoadJournal(FFolder, FEntries, FIndex) = jsCurrent) AND
      (FEntries[3] = 'Pause between edits'), 'autosave writes the latest text when due');
    AutoSave:=False;
    FEditor.Text:='Cold restart';
    Send(SDL_EVENT_WILL_ENTER_BACKGROUND);
    Send(SDL_EVENT_DID_ENTER_BACKGROUND);
    Send(SDL_EVENT_LOW_MEMORY);
    Render;
    Check(NOT Dirty AND NOT Assigned(FAtlas) AND (FFonts.DefaultFont.CacheCount = 0), 'suspend saves before releasing resources');
    Check((LoadJournal(FFolder, FEntries, FIndex) = jsCurrent) AND (FEntries[3] = 'Cold restart'),
      'a complete save exists without a quit callback');
    Send(SDL_EVENT_DID_ENTER_FOREGROUND);
    Render;
    Check(Assigned(FAtlas) AND (FCover.Drawable.Texture = FAtlas), 'resume reloads the illustrated journal');
    Send(SDL_EVENT_RENDER_DEVICE_RESET);
    Check(NOT Assigned(FAtlas) AND NOT Assigned(FCover.Drawable.Texture), 'device reset drops old application textures');
    Send(SDL_EVENT_RENDER_DEVICE_LOST);
    Check(FWindow.RecoverRenderer, 'recreate a lost journal renderer');
    Render;
    Check(Assigned(FAtlas) AND (FList[3].Image.Texture = FAtlas) AND (FEditor.Text = 'Cold restart'),
      'replacement renderer restores thumbnails without replacing live text');
  finally
    DeleteFile(FFolder + JOURNAL_FILE);
    DeleteFile(FFolder + JOURNAL_FILE + '.bak');
    RemoveDir(FFolder);
  end;
  FFolder:=OriginalFolder + JOURNAL_FILE + PathDelim;
  FEditor.Text:='Unsaved draft';
  Check(NOT Save AND Dirty AND (FEditor.Text = 'Unsaved draft'), 'failed writes preserve the draft');
  FWindow.RequestClose;
  Check(NOT FWindow.CloseRequested AND Assigned(FWindow.Host.Context.ModalControl), 'pending changes veto a close');
  FDialog.ExecuteCancel;
  FFolder:=OriginalFolder + 'broken' + PathDelim;
  if NOT CreateDir(FFolder) then raise Exception.Create('Cannot create corrupt data fixture');
  try
    Broken:=TFileStream.Create(FFolder + JOURNAL_FILE, fmCreate);
    try
      I:=1;
      Broken.WriteBuffer(I, 1);
    finally
      Broken.Free;
    end;
    Rejected:=False;
    try
      LoadJournal(FFolder, FEntries, FIndex);
    except
      on E: EReadError do Rejected:=True;
    end;
    Check(Rejected AND (FEntries[3] = 'Unsaved draft'), 'truncated journal leaves live entries intact');
    SaveJournal(FFolder, FEntries, FIndex);
    Check(FileExists(FFolder + JOURNAL_FILE + '.damaged'), 'a replacement preserves the damaged journal');
    DeleteFile(FFolder + JOURNAL_FILE + '.damaged');
    SaveJournal(FFolder, ORIGINALS, 0);
    Broken:=TFileStream.Create(FFolder + JOURNAL_FILE, fmCreate);
    Broken.Free;
    Check((LoadJournal(FFolder, FEntries, FIndex) = jsBackup) AND (FIndex = 3) AND
      (FEntries[3] = 'Unsaved draft'), 'a damaged journal falls back to the last complete save');
    SaveJournal(FFolder, ORIGINALS, 0);
    DeleteFile(FFolder + JOURNAL_FILE);
    Check((LoadJournal(FFolder, FEntries, FIndex) = jsBackup) AND (FEntries[3] = 'Unsaved draft'),
      'recovery does not overwrite the valid backup');
  finally
    DeleteFile(FFolder + JOURNAL_FILE);
    DeleteFile(FFolder + JOURNAL_FILE + '.bak');
    DeleteFile(FFolder + JOURNAL_FILE + '.damaged');
    RemoveDir(FFolder);
    FFolder:=OriginalFolder;
  end;
  Check(FWindow.SetBounds(100, 100, 352, 510), 'rotate to a small portrait window');
  Render;
  Check(FList.Visible AND (FEditor.Bounds.Height > 40) AND (FSaveButton.AbsoluteBounds.Left >= 0),
    'portrait keeps navigation, editor and save available');
end;
