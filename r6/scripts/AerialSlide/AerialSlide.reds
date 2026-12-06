module AerialSlide

// Crouch pressed in the air drops into slideFall, the game's airborne slide
// state (normally reached only by sliding off a ledge). On touchdown it
// continues as a ground slide, without the landing state.
//
// The transitions from the air states to slideFall are added by the CET part
// (AerialSlide/init.lua). This file decides when they may fire.

// Writes entries and refusals to the CET game log (gamelog.log).
public func AerialSlideDebug() -> Bool = false

// Seconds a crouch press in the air stays valid.
public func AerialSlideRequestWindow() -> Float = 1.0

public func AerialSlideNow(const scriptInterface: ref<StateGameScriptInterface>) -> Float {
  return EngineTime.ToFloat(GameInstance.GetSimTime(scriptInterface.executionOwner.GetGame()));
}

// Seconds since the time stored under `name`, large when nothing is stored.
public func AerialSlideAge(const stateContext: ref<StateContext>, name: CName, const scriptInterface: ref<StateGameScriptInterface>) -> Float {
  let stored: StateResultFloat = stateContext.GetPermanentFloatParameter(name);
  if !stored.valid {
    return 100000.0;
  }
  return AerialSlideNow(scriptInterface) - stored.value;
}

// True after an air dash out of slideFall while crouch is still held or
// toggled: the slide resumes when the dash ends.
public func AerialSlideResume(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
  return AerialSlideAge(stateContext, n"AerialSlideResumeTime", scriptInterface) <= 2.0
    && (scriptInterface.GetActionValue(n"Crouch") > 0.0 || stateContext.GetConditionBool(n"CrouchToggled"));
}

// Air dash out of slideFall (transition added by the CET part). The game
// allows it only when the dash was not used since the last ground contact.
@wrapMethod(DodgeEvents)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  let fromSlideFall: Bool = Equals(stateContext.GetStateMachineCurrentState(n"Locomotion"), n"slideFall");
  wrappedMethod(stateContext, scriptInterface);
  stateContext.SetPermanentFloatParameter(n"AerialSlideDashFix", -1.0, true);
  if fromSlideFall {
    stateContext.SetPermanentFloatParameter(n"AerialSlideResumeTime", AerialSlideNow(scriptInterface), true);
    // The dash sizes its braking from the Deceleration stat it reads on
    // entry. Coming out of a slide that stat is still halved for a moment, so
    // the dash would brake almost twice as hard. OnUpdate redoes it.
    stateContext.SetPermanentFloatParameter(n"AerialSlideDashFix", AerialSlideDeceleration(scriptInterface), true);
    if AerialSlideDebug() {
      FTLog("AerialSlide: air dash out of the mid-air slide");
    }
  }
}

// Remember a crouch press made in the air.
@wrapMethod(LocomotionAirEvents)
protected func OnUpdate(timeDelta: Float, stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(timeDelta, stateContext, scriptInterface);
  if stateContext.IsStateActive(n"Locomotion", n"slideFall") {
    // Any ground contact while sliding gives the air dash and double jump
    // back, as a landing does. Sliding in the air alone does not.
    if this.IsTouchingGround(scriptInterface) {
      stateContext.SetPermanentBoolParameter(n"disableAirDash", false, true);
      stateContext.SetPermanentIntParameter(n"currentNumberOfJumps", 0, true);
      stateContext.SetPermanentIntParameter(n"currentNumberOfAirDodges", 0, true);
    }
    return;
  }
  if this.IsTouchingGround(scriptInterface) {
    return;
  }
  AerialSlideWatchCrouch(stateContext, scriptInterface);
}

// The air dash is the ground dash state entered in the air, so a crouch
// press during it is watched here.
@wrapMethod(DodgeEvents)
protected func OnUpdate(timeDelta: Float, stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(timeDelta, stateContext, scriptInterface);
  if !this.IsTouchingGround(scriptInterface) {
    AerialSlideWatchCrouch(stateContext, scriptInterface);
  }
  // Dash out of the airborne slide: once the slide's hold on the
  // Deceleration stat is gone (the stat changes), size the dash's braking
  // again, the way a dash from a jump gets it.
  let entry: StateResultFloat = stateContext.GetPermanentFloatParameter(n"AerialSlideDashFix");
  if entry.valid && entry.value > 0.0 && (AbsF(AerialSlideDeceleration(scriptInterface) - entry.value) > 0.01 || this.GetInStateTime() >= 0.15) {
    stateContext.SetPermanentFloatParameter(n"AerialSlideDashFix", -1.0, true);
    if IsDefined(this.m_airDashDecelerationModifier) {
      this.m_airDashDecelerationModifier = this.DisableMovementDecelerationStatModifier(stateContext, scriptInterface, this.m_airDashDecelerationModifier);
      this.m_airDashDecelerationModifier = this.EnableMovementDecelerationStatModifier(stateContext, scriptInterface, this.m_airDashDecelerationModifier, this.GetStaticFloatParameterDefault("airDashMovementDecelerationModifier", -0.71));
    } else {
      if IsDefined(this.m_dashDecelerationModifier) {
        this.m_dashDecelerationModifier = this.DisableMovementDecelerationStatModifier(stateContext, scriptInterface, this.m_dashDecelerationModifier);
        this.m_dashDecelerationModifier = this.EnableMovementDecelerationStatModifier(stateContext, scriptInterface, this.m_dashDecelerationModifier, this.GetStaticFloatParameterDefault("dashMovementDecelerationModifier", -0.71));
      }
    }
  }
}

public func AerialSlideDeceleration(scriptInterface: ref<StateGameScriptInterface>) -> Float {
  return scriptInterface.GetStatsSystem().GetStatValue(Cast<StatsObjectID>(scriptInterface.executionOwnerEntityID), gamedataStatType.Deceleration);
}

// Records a crouch press of this frame as a request for the airborne slide.
public func AerialSlideWatchCrouch(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  // Jump cancels crouch in the game, so it cancels the request too.
  if scriptInterface.IsActionJustPressed(n"Jump") {
    stateContext.SetPermanentFloatParameter(n"AerialSlideRequestTime", -1000.0, true);
    return;
  }
  if scriptInterface.IsActionJustPressed(n"Crouch") || scriptInterface.IsActionJustTapped(n"ToggleCrouch") || scriptInterface.IsActionJustHeld(n"ToggleCrouch") {
    stateContext.SetPermanentFloatParameter(n"AerialSlideRequestTime", AerialSlideNow(scriptInterface), true);
  }
}

// Entry into slideFall. From a ground slide the game's own rule applies.
// From the air it needs a fresh crouch press, slide speed and forward motion.
@wrapMethod(SlideFallDecisions)
protected const func EnterCondition(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
  if stateContext.IsStateActive(n"Locomotion", n"slide") || stateContext.IsStateActive(n"Locomotion", n"slideAfterFall") {
    return wrappedMethod(stateContext, scriptInterface);
  }
  if this.IsTouchingGround(scriptInterface) {
    return false;
  }
  let requestAge: Float = AerialSlideAge(stateContext, n"AerialSlideRequestTime", scriptInterface);
  if requestAge > AerialSlideRequestWindow() && !AerialSlideResume(stateContext, scriptInterface) {
    return false;
  }

  let owner: ref<GameObject> = scriptInterface.executionOwner;
  let facts: ref<QuestsSystem> = GameInstance.GetQuestsSystem(owner.GetGame());
  let velocity: Vector4 = DefaultTransition.GetLinearVelocity(scriptInterface);
  let flat: Vector4 = new Vector4(velocity.X, velocity.Y, 0.0, 0.0);
  let speed: Float = Vector4.Length2D(velocity);
  let angle: Float = AbsF(Vector4.GetAngleBetween(owner.GetWorldForward(), flat));
  let minSpeed: Float = TweakDBInterface.GetFloat(t"playerStateMachineLocomotion.slide.minSpeedToEnter", 4.50);
  let maxAngle: Float = TweakDBInterface.GetFloat(t"playerStateMachineLocomotion.slide.enterAngleThreshold", 45.00);
  // Hard landings and worse keep their own handling (and the Lynx Paws safe roll).
  let landingType: Int32 = stateContext.GetIntParameter(n"LandingType", true);
  // slideFall leaves again past this falling speed or camera angle.
  let tooFast: Bool = this.GetVerticalSpeed(scriptInterface) <= this.GetFallingSpeedBasedOnHeight(scriptInterface, this.GetStaticFloatParameterDefault("heightToEnterFall", 9.00));
  let cameraYaw: Float = AbsF(this.GetCameraYaw(stateContext, scriptInterface));

  let allowed: Bool = scriptInterface.HasStatFlag(gamedataStatType.CanCrouch)
    && speed >= minSpeed
    && angle <= maxAngle
    && landingType < 2
    && !tooFast
    && cameraYaw < this.GetStaticFloatParameterDefault("maxCameraYawToExit", 95.00)
    && !StatusEffectSystem.ObjectHasStatusEffectWithTag(owner, n"NoSlide")
    // Overclocked Lynx Paws wall phases and safe roll.
    && facts.GetFact(n"wr_wall_active") <= 0
    && facts.GetFact(n"wr_safe_roll") <= 0;

  if AerialSlideDebug() && !allowed {
    // One line per press.
    let request: StateResultFloat = stateContext.GetPermanentFloatParameter(n"AerialSlideRequestTime");
    let logged: StateResultFloat = stateContext.GetPermanentFloatParameter(n"AerialSlideLoggedRequest");
    if !logged.valid || logged.value != request.value {
      stateContext.SetPermanentFloatParameter(n"AerialSlideLoggedRequest", request.value, true);
      FTLog(s"AerialSlide refused: speed2D=\(speed) min=\(minSpeed) angle=\(angle) max=\(maxAngle) landingType=\(landingType) tooFast=\(tooFast) cameraYaw=\(cameraYaw) vz=\(velocity.Z)");
    }
  }
  return allowed;
}

@wrapMethod(SlideFallEvents)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  if AerialSlideAge(stateContext, n"AerialSlideRequestTime", scriptInterface) > AerialSlideRequestWindow() && !AerialSlideResume(stateContext, scriptInterface) {
    return;
  }
  stateContext.SetPermanentFloatParameter(n"AerialSlideRequestTime", -1000.0, true);
  stateContext.SetPermanentFloatParameter(n"AerialSlideResumeTime", -1000.0, true);
  stateContext.SetPermanentFloatParameter(n"AerialSlideEnterTime", AerialSlideNow(scriptInterface), true);
  // Toggle crouch: an air dash clears the toggle, and the ground slide ends without it.
  if scriptInterface.GetActionValue(n"Crouch") <= 0.0 {
    stateContext.SetConditionBoolParameter(n"CrouchToggled", true, true);
  }
  if AerialSlideDebug() {
    let velocity: Vector4 = DefaultTransition.GetLinearVelocity(scriptInterface);
    FTLog(s"AerialSlide entered in the air: speed2D=\(Vector4.Length2D(velocity)) vz=\(velocity.Z) hold=\(scriptInterface.GetActionValue(n"Crouch"))");
  }
}

// Touchdown out of slideFall always continues as a slide.
@wrapMethod(SlideDecisions)
protected const func EnterCondition(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
  if wrappedMethod(stateContext, scriptInterface) {
    return true;
  }
  return stateContext.IsStateActive(n"Locomotion", n"slideFall") && this.IsTouchingGround(scriptInterface);
}

@wrapMethod(SlideEvents)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  if AerialSlideDebug() {
    let age: Float = AerialSlideAge(stateContext, n"AerialSlideEnterTime", scriptInterface);
    if age <= 10.0 {
      stateContext.SetPermanentFloatParameter(n"AerialSlideEnterTime", -1000.0, true);
      FTLog(s"AerialSlide ground slide: \(age) s after the mid-air entry, speed2D=\(Vector4.Length2D(DefaultTransition.GetLinearVelocity(scriptInterface)))");
    }
  }
}
