"""Regression tests for the aim script, driven through the Lua shim (lupa)."""
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "Mobile Version of Universal AimBot.lua"
SHIM = Path(__file__).resolve().with_name("roblox_shim.lua")
CENTER = (640.0, 360.0)
DEFAULT_FOV = 80


def approx(a, b, tol=1e-2):
    return abs(float(a) - float(b)) <= tol


@pytest.fixture()
def world():
    lupa = pytest.importorskip("lupa")
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.globals().SCRIPT_PATH = str(SCRIPT)
    lua.execute(SHIM.read_text(encoding="utf-8"))
    return lua.globals().H


def circle(H):
    c = H.circle()
    return float(c.xs), float(c.xo), float(c.ys), float(c.yo), c.visible, float(c.sizeX), float(c.sizeY)


def camera(H):
    c = H.cam()
    return float(c.x), float(c.y), float(c.z), float(c.lx), float(c.ly), float(c.lz)


# ---------------- aim origin & FOV circle placement ----------------

def test_touch_circle_is_centered_on_crosshair(world):
    H = world
    H.setDevice(True, False)        # phone: touch input only
    H.setInput("Touch", 100, 250)   # stale mouse location must be ignored
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 10)

    xs, xo, ys, yo, visible, size_x, size_y = circle(H)
    assert (xs, ys) == (0.0, 0.0)
    assert approx(xo, 640) and approx(yo, 360)
    assert visible is True
    assert approx(size_x, 2 * DEFAULT_FOV) and approx(size_y, 2 * DEFAULT_FOV)


def test_touch_aims_through_crosshair_not_mouse_location(world):
    H = world
    H.setDevice(True, False)
    H.setInput("Touch", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 60)
    assert H.target() == "Target: Enemy"
    x, y, z, lx, ly, lz = camera(H)
    assert approx(x, 0) and approx(y, 10) and approx(z, 0)
    assert approx(lx, 0) and approx(ly, 0) and approx(lz, -1)


def test_mobile_uses_crosshair_even_when_last_input_is_keyboard(world):
    H = world
    H.setDevice(True, False)
    H.setInput("Keyboard", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 5)
    _, xo, _, yo, *_ = circle(H)
    assert approx(xo, 640) and approx(yo, 360)
    assert H.target() == "Target: Enemy"


def test_controller_circle_is_centered_on_crosshair(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 10)
    _, xo, _, yo, visible, size_x, size_y = circle(H)
    assert approx(xo, 640) and approx(yo, 360)
    assert visible is True
    assert approx(size_x, 2 * DEFAULT_FOV) and approx(size_y, 2 * DEFAULT_FOV)


def test_locked_mouse_fps_camera_uses_crosshair_not_cursor(world):
    H = world
    H.setMouseBehavior("LockCenter")  # Urban Reload locks the cursor to the center
    H.setInput("MouseMovement", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 60)
    _, xo, _, yo, *_ = circle(H)
    assert approx(xo, 640) and approx(yo, 360)
    assert H.target() == "Target: Enemy"
    _, _, _, lx, ly, lz = camera(H)
    assert approx(lx, 0) and approx(lz, -1)


def test_free_mouse_circle_follows_cursor_in_viewport_space(world):
    H = world
    H.setMouseBehavior("Default")
    H.setInput("MouseMovement", 900, 560)
    H.setTargetScreen(900, 560)
    H.runFrames(1 / 60, 120)

    _, xo, _, yo, *_ = circle(H)
    # Cursor viewport position: not shifted by the 36px top-bar inset.
    assert approx(xo, 900) and approx(yo, 560)
    # The target stays under the cursor for the whole turn, so aim converges.
    assert H.target() == "Target: Enemy"
    _, _, _, lx, ly, lz = camera(H)
    assert approx(lx, 0.3616, 1e-2)
    assert approx(ly, -0.2781, 1e-2)
    assert approx(lz, -0.8901, 1e-2)

    # A target at the screen center is outside a cursor-scoped FOV.
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: None"


def test_target_search_respects_fov_radius(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(700, 360)  # 60px from the crosshair, inside the 80px FOV
    H.runFrames(1 / 60, 5)
    assert H.target() == "Target: Enemy"

    H.setTargetScreen(760, 360)  # 120px away, outside the FOV
    H.runFrames(1 / 60, 5)
    assert H.target() == "Target: None"


def test_touch_slider_changes_fov(world):
    H = world
    H.setDevice(True, False)
    H.setInput("Touch", 100, 250)
    H.setTargetScreen(*CENTER)
    assert H.sliderText("FOV Radius") == "FOV Radius: 80"

    H.touchSlider("FOV Radius", 100, 250)  # 75% of a 200px track -> 450
    assert H.sliderText("FOV Radius") == "FOV Radius: 450"
    H.runFrames(1 / 60, 1)
    _, _, _, _, _, size_x, _ = circle(H)
    assert approx(size_x, 900)


def test_mouse_slider_drag_still_works(world):
    H = world
    H.setMouseBehavior("Default")
    H.setInput("MouseMovement", 100, 250)
    H.setTargetScreen(*CENTER)
    H.mouseSlider("FOV Radius", 100, 200)  # 50% -> 300
    assert H.sliderText("FOV Radius") == "FOV Radius: 300"


# ---------------- camera override ----------------

def test_protection_enabled_by_default_and_aims_at_target(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 60)
    assert H.target() == "Target: Enemy"
    x, y, z, lx, ly, lz = camera(H)
    assert approx(x, 0) and approx(y, 10) and approx(z, 0)
    assert approx(lx, 0) and approx(ly, 0) and approx(lz, -1)


def test_game_camera_override_is_reverted_by_aim_lock(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 60)

    H.overrideCamera(5, 12, 3, 0, 0, 1)
    x, y, z, lx, ly, lz = camera(H)
    assert approx(x, 0) and approx(y, 10) and approx(z, 0)
    assert approx(lx, 0) and approx(ly, 0) and approx(lz, -1)


def test_game_camera_rewritten_in_render_stepped_is_overridden(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.runFrames(1 / 60, 20)

    H.gameCamera(5, 12, 3, 0, 0, 1)  # FPS camera module writes every RenderStepped
    H.runFrames(1 / 60, 10)
    x, y, z, lx, ly, lz = camera(H)
    assert approx(x, 0) and approx(y, 10) and approx(z, 0)
    assert approx(lx, 0) and approx(ly, 0) and approx(lz, -1)
    H.clearGameCamera()


# ---------------- wall check ----------------

def test_wall_check_blocks_solid_wall(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.addWall(0, 10, -10, True)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: None"
    assert H.healthBarFor("Enemy") is False


def test_wall_check_ignores_first_person_viewmodel(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.addViewmodelWall(0, 10, -10)
    H.runFrames(1 / 60, 60)
    assert H.target() == "Target: Enemy"
    assert approx(camera(H)[5], -1)


def test_wall_check_ignores_non_collidable_parts(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.addWall(0, 10, -10, False)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: Enemy"


def test_wall_check_ignores_point_blank_weapon_part(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.addWall(0, 10, -1.5, True)  # unnamed first-person gun 1.5 studs from camera
    H.runFrames(1 / 60, 5)
    assert H.target() == "Target: Enemy"


def test_wall_check_still_blocks_wall_behind_weapon(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.addWall(0, 10, -1.5, True)
    H.addWall(0, 10, -10, True)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: None"


# ---------------- custom rigs / health bars ----------------

def test_custom_rig_hitbox_part_fallback(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(*CENTER)
    H.renameEnemyAimPart("Hitbox")
    H.runFrames(1 / 60, 5)
    assert H.target() == "Target: Enemy"
    assert H.healthBarFor("Enemy") is True
