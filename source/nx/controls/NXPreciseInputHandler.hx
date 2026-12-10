package nx.controls;

#if switch
import haxe.Int64;
import flixel.input.gamepad.FlxGamepadInputID;
import funkin.PlayerSettings;
import funkin.input.PreciseInputManager;
import funkin.play.notes.NoteDirection;
import nx.NXMain;
import nx.controls.NXControlButton;

/**
 * Reads the note buttons straight from the Switch controller (precise timing), using the player's gamepad bindings
 * from Options > Controls, so a remapped button works in songs. The bindings are read again after they are saved.
 */
class NXPreciseInputHandler
{
  public var onButtonPressed:Null<(NoteDirection, Int64, Int) -> Void> = null;
  public var onButtonReleased:Null<(NoteDirection, Int64, Int) -> Void> = null;

  /** Set when the controls are saved, so the next update reads the new bindings. */
  public static var bindingsDirty:Bool = true;

  static final DIRECTIONS:Array<NoteDirection> = [NoteDirection.LEFT, NoteDirection.DOWN, NoteDirection.UP, NoteDirection.RIGHT];

  var _buttons:Array<NXControlButton> = [];
  var _directions:Array<NoteDirection> = [];
  var _prev:Array<Bool> = [];

  public function new() {}

  /**
   * Update the input handler - should be called every frame.
   * Checks for button state changes and dispatches events.
   */
  public function update():Void
  {
    var controller = NXMain.nxController;
    if (controller == null) return;

    if (bindingsDirty) refreshBindings();

    var timestamp = getCurrentTimestamp();

    for (i in 0..._buttons.length)
    {
      var current = controller.isPressed(_buttons[i]);
      if (current && !_prev[i])
      {
        if (onButtonPressed != null) onButtonPressed(_directions[i], timestamp, i);
      }
      else if (!current && _prev[i])
      {
        if (onButtonReleased != null) onButtonReleased(_directions[i], timestamp, i);
      }
      _prev[i] = current;
    }
  }

  function refreshBindings():Void
  {
    var controls = PlayerSettings.player1?.controls;
    if (controls == null) return;
    bindingsDirty = false;

    var buttons:Array<NXControlButton> = [];
    var directions:Array<NoteDirection> = [];
    for (direction in DIRECTIONS)
    {
      for (id in PreciseInputManager.getButtonsForDirection(controls, direction))
      {
        var button = toNXButton(id);
        if (button == null) continue;
        buttons.push(button);
        directions.push(direction);
      }
    }

    // Release anything held under the old bindings so no note stays pressed.
    if (onButtonReleased != null)
    {
      var timestamp = getCurrentTimestamp();
      for (i in 0..._buttons.length)
        if (_prev[i]) onButtonReleased(_directions[i], timestamp, i);
    }

    _buttons = buttons;
    _directions = directions;
    _prev = [for (_ in buttons) false];
  }

  /**
   * FlxGamepadInputID (as saved by the controls menu) to the physical Switch button. The face buttons follow the
   * port's SDL mapping, where the right face button (A) is reported as FlxGamepadInputID.B, and so on.
   * The sticks are left out, as before: they would hit notes by drifting.
   */
  static function toNXButton(id:FlxGamepadInputID):Null<NXControlButton>
  {
    return switch (id)
    {
      case FlxGamepadInputID.A: NXControlButton.B;
      case FlxGamepadInputID.B: NXControlButton.A;
      case FlxGamepadInputID.X: NXControlButton.Y;
      case FlxGamepadInputID.Y: NXControlButton.X;
      case FlxGamepadInputID.DPAD_UP: NXControlButton.UP;
      case FlxGamepadInputID.DPAD_DOWN: NXControlButton.DOWN;
      case FlxGamepadInputID.DPAD_LEFT: NXControlButton.LEFT;
      case FlxGamepadInputID.DPAD_RIGHT: NXControlButton.RIGHT;
      case FlxGamepadInputID.LEFT_SHOULDER: NXControlButton.L;
      case FlxGamepadInputID.RIGHT_SHOULDER: NXControlButton.R;
      case FlxGamepadInputID.LEFT_TRIGGER: NXControlButton.ZL;
      case FlxGamepadInputID.RIGHT_TRIGGER: NXControlButton.ZR;
      case FlxGamepadInputID.LEFT_STICK_CLICK: NXControlButton.STICK_L;
      case FlxGamepadInputID.RIGHT_STICK_CLICK: NXControlButton.STICK_R;
      case FlxGamepadInputID.START: NXControlButton.PLUS;
      case FlxGamepadInputID.BACK: NXControlButton.MINUS;
      default: null;
    };
  }

  private static function getCurrentTimestamp():Int64
  {
    return PreciseInputManager.getCurrentTimestamp();
  }

  public function destroy():Void
  {
    onButtonPressed = null;
    onButtonReleased = null;
  }
}
#end
