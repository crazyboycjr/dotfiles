import XMonad
import XMonad.Config.Desktop (desktopConfig)
import XMonad.Util.SpawnOnce (spawnOnce)

import XMonad.Hooks.EwmhDesktops (ewmh, ewmhFullscreen)
import XMonad.Actions.ToggleFullFloat (toggleFullFloat, toggleFullFloatEwmhFullscreen)

import XMonad.Hooks.ManageDocks (avoidStruts, manageDocks)
import XMonad.Hooks.ManageHelpers (doCenterFloat, doFullFloat, doRectFloat, isFullscreen, isInProperty, (/=?))
import XMonad.Layout.NoBorders (SetsAmbiguous(..), hasBorder, lessBorders)

import qualified Data.Map as M
import Data.Monoid (All(..))
import Text.Printf (printf)

import qualified XMonad.StackSet as W

import XMonad.Layout.MultiToggle (Toggle(..), mkToggle, single)
import XMonad.Layout.MultiToggle.Instances (StdTransformers(FULL))

import Graphics.X11.ExtraTypes.XF86
import XMonad.Util.Brightness as Bright

import XMonad.Layout.BoringWindows
    (boringWindows, focusDown, focusMaster, focusUp, swapDown, swapUp)  -- required for Scratchpads
import XMonad.Layout.MyMinimize (minimize)   -- required for Scratchpads
import XMonad.Util.MyExclusiveScratchpads
    ( ExclusiveScratchpad(XSP)
    , ExclusiveScratchpads
    , defaultFloating
    , mkXScratchpads
    , scratchpadAction
    , xScratchpadsManageHook
    )
import XMonad.Actions.CycleWS (nextWS, prevWS)
import XMonad.Actions.MouseGestures (Direction2D(D, L, R, U), mouseGesture)

import XMonad.Hooks.RefocusLast (refocusLastLayoutHook)
import XMonad.Actions.ScreenZoom (spawnUnzoomed)
import XMonad.Actions.ScreenZoom.AltReplay (altReplayZoom)

myModMask = mod4Mask
altMask   = mod1Mask
myTerminal = "alacritty --config-file ~/.config/alacritty/xmonad.yml"
myFocusFollowsMouse = False
myClickJustFocuses = False

myStartupHook :: X ()
myStartupHook = do
    spawnOnce "$HOME/.config/polybar/launch.sh"

myWorkspaces :: [String]
myWorkspaces = ["web", "code", "III", "IV", "im", "VI", "VII",  "VIII", "misc"]

myLauncher :: String
myLauncher = "rofi -modi drun,run -show drun -font \"DejaVu Sans 16\" -show-icons"

appDock, appFloat, appCenter, appIgnore, appIM :: [String]
appDock     = ["Polybar"] -- use "Polybar" instead "polybar" because somehow only the former works
appFloat    = ["Dia", "Gimp", "krita", "pomatez"]
appCenter   = ["pinentry-qt", "feh", "MPlayer", "Zenity", "Pavucontrol", "org.gnome.Nautilus", "Eog", "idaq64.exe"]
appIgnore   = []
appIM       = ["dingtalk", "wechat.exe"]
appPreview  = "org.gnome.NautilusPreviewer" -- sushi 46+ is GTK4 and no longer capitalises the class
appFloatTitle = ["Advanced Search"] -- Zotero search window, matches _NET_WM_NAME

-- | Helper to read a property
-- getProp :: Atom -> Window -> X (Maybe [CLong])
getProp a w = withDisplay $ \dpy -> io $ getWindowProperty32 dpy a w

-- | Check if window is DIALOG window
checkDialog :: Query Bool
checkDialog = ask >>= \w -> liftX $ do
    a      <- getAtom "_NET_WM_WINDOW_TYPE"
    dialog <- getAtom "_NET_WM_WINDOW_TYPE_DIALOG"
    mbr    <- getProp a w
    case mbr of
        Just [r] -> return $ fromIntegral r == dialog
        _        -> return False

-- checkGnomeNautilus :: Query Bool
-- checkGnomeNautilus = do
--     name <- stringProperty "_NET_WM_NAME"
--     aname <- appName
--     cname <- className
--     let msg = printf "_NET_WM_NAME: %s; WM_CLASS: %s, %s\n" name aname cname
--     io $ appendFile "/tmp/xmonad.log" msg
--     return $ cname == "TelegramDesktop"


doLower :: ManageHook
doLower = ask >>= \w -> liftX $ withDisplay $ \dpy -> io (lowerWindow dpy w) >> mempty

-- sushi (GTK4) maps before its content loads and never places itself, so give it a fixed centred box
doPreview :: ManageHook
doPreview = doRectFloat (W.RationalRect (1/6) (1/6) (2/3) (2/3))

-- silent sizes itself to its content and draws its own rounded edge. hasBorder drops the border
-- inside the layout pass that first places the window, so it never flips 1460 -> 1456 -> 1460
doSilent :: ManageHook
doSilent = hasBorder False <+> doCenterFloat

-- lessBorders only to make hasBorder work: no window loses its border for being alone or full
data KeepBorders = KeepBorders deriving (Read, Show)

instance SetsAmbiguous KeepBorders where
    hiddens _ _ _ _ _ = []

-- rex-blood, whose quick terminal is a window of the same class
isRex, isRexQuick :: Query Bool
isRex = className =? "Io.github.archcorsair.RexBlood" <&&> title /=? "Quick Terminal"
isRexQuick = className =? "Io.github.archcorsair.RexBlood" <&&> title =? "Quick Terminal"

isNotification :: Query Bool
isNotification = isInProperty "_NET_WM_WINDOW_TYPE" "_NET_WM_WINDOW_TYPE_NOTIFICATION"

myManageHook' :: ManageHook
myManageHook' = (composeAll . concat)
    [ [isNotification --> doIgnore]
    , [isFullscreen --> doFullFloat]
    , [ checkDialog --> doCenterFloat ]
    , [ className =? appPreview --> doPreview ]
    , [ className =? "silent" --> doSilent ]
    , [ isRexQuick --> doRectFloat (W.RationalRect 0 0 1 (1/2)) ]
    , [ className =? a --> doLower       | a <- appDock ]
    , [ className =? a --> doFloat       | a <- appFloat ]
    , [ title =? a --> doFloat | a <- appFloatTitle]
    , [ className =? a --> doCenterFloat | a <- appCenter ]
    , [ className =? a --> doIgnore      | a <- appIgnore ]
    , [ className =? a --> doShift "im"  | a <- appIM ]
    ]

audioVolumeMute, audioVolumeUp, audioVolumeDown :: X ()
audioVolumeMute = spawn "amixer -q set Master toggle"
audioVolumeUp = spawn "amixer -q set Master 5%+"
audioVolumeDown = spawn "amixer -q set Master 5%-"

myKeys :: XConfig Layout -> M.Map (ButtonMask, KeySym) (X ())
myKeys conf@XConfig { modMask = modm } = M.fromList
    -- Spawn the launcher using command specified by myLauncher.
    [ ((modm, xK_p), spawn myLauncher)

    , ((modm, xK_f), sendMessage $ Toggle FULL)
    -- The focused window over the whole screen, bar included; again to put it back
    , ((modm .|. shiftMask, xK_f), withFocused toggleFullFloat)

    -- Scratchpad
    , ((0, xK_F1), scratchpadAction scratchpads "rex")
    , ((modm, xK_F1), scratchpadAction scratchpads "terminal-0")
    , ((0, xK_F3), scratchpadAction scratchpads "terminal-1")
    , ((0, xK_F4), scratchpadAction scratchpads "terminal-2")
    -- rex-blood shows and hides its quick terminal itself
    , ((shiftMask, xK_F1), spawn "rex-blood --quick")

    -- Overloaded by boringWindows to skip boring windows
    , ((modm, xK_Tab), focusDown)
    , ((modm .|. shiftMask, xK_Tab), focusUp)
    , ((modm, xK_j), focusDown)
    , ((modm, xK_k), focusUp)
    , ((modm, xK_m), focusMaster)
    , ((modm .|. shiftMask, xK_j), swapDown)
    , ((modm .|. shiftMask, xK_k), swapUp)

    -- DDC/CI
    , ((modm .|. shiftMask, xK_i), spawn "~/.xmonad/switch-kvm-win11.sh")
    , ((modm .|. shiftMask, xK_o), spawn "~/.xmonad/switch-kvm-macos.sh")

    -- Lock the screen with the login screen's looks, unzoomed first
    , ((modm .|. shiftMask, xK_l), spawnUnzoomed "gpui-greeter lock")

    -- Screenshot; spawnUnzoomed zooms out to 1x first, a full-screen shot keeps
    -- the zoomed view
    , ((0, xK_Print), spawnUnzoomed "xfce4-screenshooter")
    , ((shiftMask, xK_Print), spawnUnzoomed "xfce4-screenshooter --region --save $PICTURES")
    , ((altMask, xK_Print), spawnUnzoomed "xfce4-screenshooter --window --save $PICTURES")
    , ((controlMask, xK_Print), spawn "xfce4-screenshooter --fullscreen --clipboard ")
    , ((shiftMask .|. controlMask, xK_Print), spawnUnzoomed "xfce4-screenshooter --region --clipboard")
    , ((altMask .|. controlMask, xK_Print), spawnUnzoomed "xfce4-screenshooter --window --clipboard")

    -- Switch workspace
    -- , ((0, xK_F1), windows $ W.greedyView (XMonad.workspaces conf !! 0))
    -- , ((0, xK_F3), windows $ W.greedyView (XMonad.workspaces conf !! 1))
    -- , ((0, xK_F4), windows $ W.greedyView (XMonad.workspaces conf !! 2))

    -- Mute, increase and decrease volume.
    , ((0, xF86XK_AudioMute), spawn "amixer -q set Master toggle")
    , ((0, xF86XK_AudioLowerVolume), spawn "amixer -q set Master 5%-")
    , ((0, xF86XK_AudioRaiseVolume), spawn "amixer -q set Master 5%+")

    -- Audio previous.
    , ((0, 0x1008FF16), return ())

    -- Play/pause.
    , ((0, 0x1008FF14), return ())

    -- Audio next.
    , ((0, 0x1008FF17), return ())

    -- Brightness.
    , ((0, xF86XK_MonBrightnessUp), Bright.increase)
    , ((0, xF86XK_MonBrightnessDown), Bright.decrease)
    ]

gestures, gesturesExtraLayer :: M.Map [Direction2D] (Window -> X ())
gestures = M.fromList
    [ ([]    , focus)
    , ([U]   , const $ spawnUnzoomed "xfce4-screenshooter --region --clipboard")
    , ([D]   , \w -> focus w >> kill)
    , ([L]   , const nextWS)
    , ([R]   , const prevWS)
    , ([R, D], const $ sendMessage NextLayout)
    , ([R, U], const $ sendMessage FirstLayout)
    ]
gesturesExtraLayer = M.fromList
    [ ([]    , focus)
    , ([U]   , const $ sendMessage FirstLayout)
    , ([D]   , const $ sendMessage NextLayout)
    , ([L]   , focus)
    , ([R]   , focus)
    ]

myMouseBindings :: XConfig Layout -> M.Map (ButtonMask, Button) (Window -> X ())
myMouseBindings XConfig { modMask = modm } = M.fromList
    [ ((modm, button2)                , mouseGesture gestures)
    , ((modm .|. shiftMask, button2)  , mouseGesture gesturesExtraLayer)
    , ((modm, button4)                , const swapUp)
    , ((modm, button5)                , const swapDown)
    , ((modm .|. shiftMask, button4)  , const audioVolumeUp)
    , ((modm .|. shiftMask, button5)  , const audioVolumeDown)
    , ((modm .|. controlMask, button4), const $ sendMessage Shrink)
    , ((modm .|. controlMask, button5), const $ sendMessage Expand)
    ]

exclusiveScratchpads :: ExclusiveScratchpads
exclusiveScratchpads = mkXScratchpads
    [ ("rex", "rex-blood", isRex)
    , ("terminal-0", "alacritty --title scratch-0", title =? "scratch-0")
    , ("terminal-1", "alacritty --title scratch-1", title =? "scratch-1")
    , ("terminal-2", "alacritty --title scratch-2", title =? "scratch-2")
    ]
    -- the terminals ask for the whole screen themselves
    ((isRex --> doFullFloat) <+> defaultFloating)

regularScratchpads :: ExclusiveScratchpads
regularScratchpads =
    [XSP "term" "urxvt -name scratchpad" (appName =? "scratchpad") defaultFloating []]

scratchpads :: ExclusiveScratchpads
scratchpads = exclusiveScratchpads ++ regularScratchpads

myScratchpadManageHook :: ManageHook
myScratchpadManageHook = xScratchpadsManageHook scratchpads

myManageHook :: ManageHook
myManageHook = myScratchpadManageHook <+> manageDocks <+> myManageHook'

myHandleEventHook :: Event -> X All
myHandleEventHook e = handle e >> return (All True)
-- myHandleEventHook e = return (All True)

-- extend this to handle low-level XEvent
handle :: Event -> X ()
handle = const $ return ()
-- handle e = io $ appendFile "/tmp/xmonad.log" (show e ++ "\n")
-- handle e = io $ appendFile "/tmp/xmonad.log" (show e ++ "\n")

-- remember to make it the correct order to avoid unexpected behaviors
-- refocusLastLayoutHook must be executed later than mkToggle
-- minimize and boringWindows must be executed later than avoidStruts
myLayoutHook =
    lessBorders KeepBorders . refocusLastLayoutHook . minimize . boringWindows . avoidStruts . mkToggle (single FULL)

main = do
    -- desktop zoom: altReplayZoom (Alt+scroll) or superHoldZoom (Super+Alt+scroll)
    -- toggleFullFloatEwmhFullscreen: leaving fullscreen restores a floating window's size and
    -- place; plain ewmhFullscreen sinks it into the tiling layer
    xmonad $ toggleFullFloatEwmhFullscreen . ewmhFullscreen . ewmh . altReplayZoom $ desktopConfig
        { modMask           = myModMask
        , terminal          = myTerminal
        , borderWidth       = 2
        , focusFollowsMouse = myFocusFollowsMouse
        , clickJustFocuses  = myClickJustFocuses
        , workspaces        = myWorkspaces
        , keys              = \c -> myKeys c `M.union` keys def c
        , mouseBindings     = \c -> myMouseBindings c `M.union` mouseBindings def c
        , startupHook       = myStartupHook <+> startupHook desktopConfig
        , manageHook        = myManageHook <+> manageHook desktopConfig
        , handleEventHook   = myHandleEventHook <+> handleEventHook desktopConfig
        , layoutHook        = myLayoutHook . layoutHook $ desktopConfig
        }
