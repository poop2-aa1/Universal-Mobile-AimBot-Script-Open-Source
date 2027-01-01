"""Regression tests for "Mobile Version of Universal AimBot.lua".

Roblox's engine cannot run outside Roblox, so these tests load the real script
inside an embedded Lua runtime (lupa) against a compact Roblox API shim
(tests/roblox_shim.lua). They cover the behavior fixed in this change:

* FOV circle and aim origin follow the crosshair (screen center) with a controller.
* Aimbot still applies when the game overwrites Camera.CFrame every frame (Urban Reload FPS camera).
* Wall check ignores first-person viewmodels, local character and non-collidable parts.
* Custom rigs whose aim part is not literally named "Head" still resolve.
* Protection is enabled by default, matching the ON state of the UI toggle.
"""

from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
SCRIPT = ROOT / "Mobile Version of Universal AimBot.lua"
SHIM = Path(__file__).resolve().with_name("roblox_shim.lua")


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
    return c.xs, c.xo, c.ys, c.yo, c.visible, c.sizeX, c.sizeY


def camera(H):
    c = H.cam()
    return c.x, c.y, c.z, c.lx, c.ly, c.lz


def test_controller_circle_is_centered_on_crosshair(world):
    H = world
    H.setInput("Gamepad1", 100, 250)  # stale mouse position far from the crosshair
    H.setTargetScreen(640, 360)
    H.runFrames(1 / 60, 60)

    xs, xo, ys, yo, visible, size_x, size_y = circle(H)
    assert (float(xs), float(xo), float(ys), float(yo)) == (0.5, 0.0, 0.5, 0.0)
    assert visible is True
    assert approx(size_x, 40) and approx(size_y, 40)


def test_protection_enabled_by_default_and_aims_at_target(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(640, 360)
    H.runFrames(1 / 60, 60)

    assert H.target() == "Target: Enemy"
    x, y, z, lx, ly, lz = camera(H)
    assert approx(x, 0) and approx(y, 10) and approx(z, 0)
    assert approx(lx, 0) and approx(ly, 0) and approx(lz, -1)


def test_game_camera_override_is_reverted_by_aim_lock(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(640, 360)
    H.runFrames(1 / 60, 60)

    H.overrideCamera(5, 12, 3, 0, 0, 1)  # FPS game rewrites the camera each frame
    x, y, z, lx, ly, lz = camera(H)
    assert approx(x, 0) and approx(y, 10) and approx(z, 0)
    assert approx(lx, 0) and approx(ly, 0) and approx(lz, -1)


def test_controller_target_search_uses_crosshair_not_mouse(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(760, 360)  # 120px right of crosshair, outside FOV 20
    H.runFrames(1 / 60, 5)
    assert H.target() == "Target: None"


def test_mouse_circle_follows_cursor_and_uses_cursor_origin(world):
    H = world
    H.setInput("MouseMovement", 900, 560)
    H.setTargetScreen(900, 560)
    H.runFrames(1 / 60, 5)

    xs, xo, ys, yo, _, _, _ = circle(H)
    assert approx(xs, 0) and approx(xo, 900)
    assert approx(ys, 0) and approx(yo, 560)
    assert H.target() == "Target: Enemy"

    # Target at the crosshair center is far from the mouse cursor -> ignored in mouse mode.
    H.setTargetScreen(640, 360)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: None"


def test_wall_check_blocks_solid_wall(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(640, 360)
    H.addWall(0, 10, -10, True)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: None"


def test_wall_check_ignores_first_person_viewmodel(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(640, 360)
    H.addViewmodelWall(0, 10, -10)
    H.runFrames(1 / 60, 60)
    assert H.target() == "Target: Enemy"
    _, _, _, _, _, _, lz = camera(H)
    assert approx(lz, -1)


def test_wall_check_ignores_non_collidable_parts(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(640, 360)
    H.addWall(0, 10, -10, False)
    H.runFrames(1 / 60, 3)
    assert H.target() == "Target: Enemy"


def test_custom_rig_hitbox_part_fallback(world):
    H = world
    H.setInput("Gamepad1", 100, 250)
    H.setTargetScreen(640, 360)
    H.renameEnemyAimPart("Hitbox")  # Urban Reload style custom hitbox naming
    H.runFrames(1 / 60, 5)
    assert H.target() == "Target: Enemy"
