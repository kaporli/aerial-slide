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
  if !this.m_crouching || !this.IsTouchingGround(scriptInterface) {
    AerialSlideJumpCamera(stateContext, scriptInterface, 0);
  }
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

// The modifier that lets V shoot during the mod's slides, held while it is
// granted. The field itself is not saved, so it is null after a load.
@addField(PlayerPuppet)
public let aerialSlideFireMod: ref<gameStatModifierData>;

// Grants or takes back the game's CanWeaponShootWhileSliding flag (the
// effect of the Reflexes perk that allows shooting while sliding). One modifier at most, so a repeated grant does
// nothing and a take-back always removes the one that was added.
public func AerialSlideAllowFire(player: ref<PlayerPuppet>, active: Bool) -> Void {
  if !IsDefined(player) {
    return;
  }
  let stats: ref<StatsSystem> = GameInstance.GetStatsSystem(player.GetGame());
  let id: StatsObjectID = Cast<StatsObjectID>(player.GetEntityID());
  if active && !IsDefined(player.aerialSlideFireMod) {
    player.aerialSlideFireMod = RPGManager.CreateStatModifier(gamedataStatType.CanWeaponShootWhileSliding, gameStatModifierType.Additive, 1.0);
    stats.AddModifier(id, player.aerialSlideFireMod);
  } else {
    if !active && IsDefined(player.aerialSlideFireMod) {
      stats.RemoveModifier(id, player.aerialSlideFireMod);
      player.aerialSlideFireMod = null;
    }
  }
}

// Death and unloading end the slide without a state exit.
@wrapMethod(PlayerPuppet)
protected cb func OnDeath(evt: ref<gameDeathEvent>) -> Bool {
  if IsDefined(this.aerialSlideFireMod) {
    GameObject.PlaySoundEvent(this, n"lcm_fs_additional_slide_stop");
  }
  AerialSlideAllowFire(this, false);
  return wrappedMethod(evt);
}

@wrapMethod(PlayerPuppet)
protected cb func OnDetach() -> Bool {
  if IsDefined(this.aerialSlideFireMod) {
    GameObject.PlaySoundEvent(this, n"lcm_fs_additional_slide_stop");
  }
  AerialSlideAllowFire(this, false);
  return wrappedMethod();
}

// The camera's jump animation starts on the game's Jump and DoubleJump
// animation events and ends on Dodge or Land. After Jump it also ends by
// itself after 1 s, after DoubleJump only on one of those events. These
// wraps keep track of it, so the slide entry sends Land only when needed.
// kind: 1 jump, 2 double jump, 0 ended.
public func AerialSlideJumpCamera(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>, kind: Int32) -> Void {
  stateContext.SetPermanentIntParameter(n"AerialSlideJumpCamera", kind, true);
  stateContext.SetPermanentFloatParameter(n"AerialSlideJumpCameraTime", AerialSlideNow(scriptInterface), true);
}

public func AerialSlideJumpCameraOn(const stateContext: ref<StateContext>, const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
  if !AerialSlideHandsEmpty(scriptInterface) {
    return false;
  }
  let kind: Int32 = stateContext.GetIntParameter(n"AerialSlideJumpCamera", true);
  return kind == 2 || kind == 1 && AerialSlideAge(stateContext, n"AerialSlideJumpCameraTime", scriptInterface) < 1.0;
}

// With something in V's hands the camera plays the held item's jump
// animation instead, which has no camera drop; Land would only add its
// landing dip. The camera picks this when the jump starts and keeps it.
public func AerialSlideHandsEmpty(const scriptInterface: ref<StateGameScriptInterface>) -> Bool {
  let items: ref<TransactionSystem> = scriptInterface.GetTransactionSystem();
  let owner: ref<GameObject> = scriptInterface.executionOwner;
  return !IsDefined(items.GetItemInSlot(owner, t"AttachmentSlots.WeaponRight")) && !IsDefined(items.GetItemInSlot(owner, t"AttachmentSlots.WeaponLeft"));
}

@wrapMethod(JumpEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  AerialSlideJumpCamera(stateContext, scriptInterface, AerialSlideHandsEmpty(scriptInterface) ? 1 : 0);
}

@wrapMethod(CoolExitJumpEvents)
protected func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  AerialSlideJumpCamera(stateContext, scriptInterface, AerialSlideHandsEmpty(scriptInterface) ? 1 : 0);
}

@wrapMethod(DoubleJumpEvents)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  AerialSlideJumpCamera(stateContext, scriptInterface, AerialSlideHandsEmpty(scriptInterface) ? 2 : 0);
}

@wrapMethod(AbstractLandEvents)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  AerialSlideJumpCamera(stateContext, scriptInterface, 0);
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
  // Every air state tells the animation V is airborne, and the slide pose
  // then lasts only for its entry before the falling pose takes over. Say
  // grounded, so the slide pose holds until touchdown.
  let pose: ref<AnimFeature_PlayerLocomotionStateMachine> = new AnimFeature_PlayerLocomotionStateMachine();
  pose.inAirState = false;
  scriptInterface.SetAnimationParameterFeature(n"LocomotionStateMachine", pose);
  if AerialSlideAge(stateContext, n"AerialSlideRequestTime", scriptInterface) > AerialSlideRequestWindow() && !AerialSlideResume(stateContext, scriptInterface) {
    return;
  }
  stateContext.SetPermanentFloatParameter(n"AerialSlideRequestTime", -1000.0, true);
  stateContext.SetPermanentFloatParameter(n"AerialSlideResumeTime", -1000.0, true);
  stateContext.SetPermanentFloatParameter(n"AerialSlideEnterTime", AerialSlideNow(scriptInterface), true);
  // Shooting is allowed from here until the ground slide ends. A dash out
  // takes it back, and a resumed slide grants it again.
  AerialSlideAllowFire(scriptInterface.executionOwner as PlayerPuppet, true);
  // The slide animation starts the slide sound 0.33 s in, here still in the
  // air. It is stopped then, and started again at touchdown.
  stateContext.SetPermanentBoolParameter(n"AerialSlideAirSilent", false, true);
  // The camera keeps playing the jump camera animation until the game's
  // landing event, which a slide from the air never gets. Over the slide pose
  // it sinks the camera into V's legs. Send the landing event and the crouch
  // value a ground slide has, so the camera goes to its slide behaviour now.
  if AerialSlideJumpCameraOn(stateContext, scriptInterface) {
    scriptInterface.PushAnimationEvent(n"Land");
    scriptInterface.SetAnimationParameterFloat(n"crouch", 1.0);
    stateContext.SetPermanentBoolParameter(n"AerialSlideCrouchPose", true, true);
    AerialSlideJumpCamera(stateContext, scriptInterface, 0);
  }
  // Toggle crouch: an air dash clears the toggle, and the ground slide ends without it.
  if scriptInterface.GetActionValue(n"Crouch") <= 0.0 {
    stateContext.SetConditionBoolParameter(n"CrouchToggled", true, true);
  }
  if AerialSlideDebug() {
    let velocity: Vector4 = DefaultTransition.GetLinearVelocity(scriptInterface);
    FTLog(s"AerialSlide entered in the air: speed2D=\(Vector4.Length2D(velocity)) vz=\(velocity.Z) hold=\(scriptInterface.GetActionValue(n"Crouch"))");
  }
}

// Puts back the crouch value set for the camera at the airborne slide entry,
// when the slide ends without a ground slide (which sets its own).
public func AerialSlideEndCrouchPose(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  let set: StateResultBool = stateContext.GetPermanentBoolParameter(n"AerialSlideCrouchPose");
  if set.valid && set.value {
    stateContext.SetPermanentBoolParameter(n"AerialSlideCrouchPose", false, true);
    scriptInterface.SetAnimationParameterFloat(n"crouch", 0.0);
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
  // The ground slide owns the crouch value from here.
  stateContext.SetPermanentBoolParameter(n"AerialSlideCrouchPose", false, true);
  // A pending stop belongs to an earlier slide.
  stateContext.SetPermanentFloatParameter(n"AerialSlideSoundStopAt", -1.0, true);
  let silent: StateResultBool = stateContext.GetPermanentBoolParameter(n"AerialSlideAirSilent");
  if silent.valid && silent.value {
    stateContext.SetPermanentBoolParameter(n"AerialSlideAirSilent", false, true);
    AerialSlideTouchdownSound(scriptInterface);
  }
  if AerialSlideDebug() {
    let age: Float = AerialSlideAge(stateContext, n"AerialSlideEnterTime", scriptInterface);
    if age <= 10.0 {
      stateContext.SetPermanentFloatParameter(n"AerialSlideEnterTime", -1000.0, true);
      FTLog(s"AerialSlide ground slide: \(age) s after the mid-air entry, speed2D=\(Vector4.Length2D(DefaultTransition.GetLinearVelocity(scriptInterface)))");
    }
  }
}

// Any other state ends what the airborne slide set.
@wrapMethod(LocomotionEventsTransition)
public func OnEnter(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  if !IsDefined(this as SlideEvents) && !IsDefined(this as SlideFallEvents) {
    AerialSlideEndSound(stateContext, scriptInterface);
    AerialSlideAllowFire(scriptInterface.executionOwner as PlayerPuppet, false);
    AerialSlideEndCrouchPose(stateContext, scriptInterface);
  }
}

@wrapMethod(LocomotionEventsTransition)
public func OnForcedExit(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(stateContext, scriptInterface);
  AerialSlideEndSound(stateContext, scriptInterface);
  AerialSlideAllowFire(scriptInterface.executionOwner as PlayerPuppet, false);
  AerialSlideEndCrouchPose(stateContext, scriptInterface);
}

// Slide sound. The game starts it from the slide animation and stops it only
// when a ground slide (or a dash out of one) ends.

// The airborne slide ended without a ground slide: stop the sound now, and
// once more when a slide animation still blending out could have started it.
public func AerialSlideEndSound(stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
  if !IsDefined(player) || !IsDefined(player.aerialSlideFireMod) {
    return;
  }
  SlideEvents.StopSlideSoundEffect(scriptInterface);
  stateContext.SetPermanentFloatParameter(n"AerialSlideSoundStopAt", AerialSlideNow(scriptInterface) + 0.4, true);
  stateContext.SetPermanentBoolParameter(n"AerialSlideAirSilent", false, true);
}

// Touchdown: the slide sound of the surface under V, as the slide animation
// plays it on the ground.
public func AerialSlideTouchdownSound(scriptInterface: ref<StateGameScriptInterface>) -> Void {
  let owner: ref<GameObject> = scriptInterface.executionOwner;
  let at: Vector4 = owner.GetWorldPosition();
  let hit: TraceResult;
  let queries: ref<SpatialQueriesSystem> = GameInstance.GetSpatialQueriesSystem(owner.GetGame());
  let start: Vector4 = new Vector4(at.X, at.Y, at.Z + 0.3, 1.0);
  let finish: Vector4 = new Vector4(at.X, at.Y, at.Z - 1.0, 1.0);
  // Roads and platforms can sit over terrain. Only look underneath when
  // the static geometry query misses, as it does on open ground.
  let found: Bool = queries.SyncRaycastByCollisionGroup(start, finish, n"Static", hit, true, false);
  if !found || !TraceResult.IsValid(hit) {
    found = queries.SyncRaycastByCollisionGroup(start, finish, n"Terrain", hit, true, false);
  }
  let sound: CName = n"";
  if found && TraceResult.IsValid(hit) {
    sound = AerialSlideSurfaceSound(hit.material);
  }
  if AerialSlideDebug() {
    FTLog(s"AerialSlide touchdown sound: material=\(hit.material) sound=\(sound)");
  }
  if IsNameValid(sound) {
    GameObject.PlaySoundEvent(owner, sound);
  }
}

@wrapMethod(LocomotionEventsTransition)
public func OnUpdate(timeDelta: Float, stateContext: ref<StateContext>, scriptInterface: ref<StateGameScriptInterface>) -> Void {
  wrappedMethod(timeDelta, stateContext, scriptInterface);
  let stopAt: StateResultFloat = stateContext.GetPermanentFloatParameter(n"AerialSlideSoundStopAt");
  if stopAt.valid && stopAt.value > 0.0 && AerialSlideNow(scriptInterface) >= stopAt.value {
    stateContext.SetPermanentFloatParameter(n"AerialSlideSoundStopAt", -1.0, true);
    SlideEvents.StopSlideSoundEffect(scriptInterface);
  }
  // Airborne slide: the animation starts the sound 0.33 s in. Stop it every
  // frame around that moment, so it is cut within a frame, and keep it off
  // until touchdown.
  let inState: Float = this.GetInStateTime();
  if IsDefined(this as SlideFallEvents) && inState >= 0.3 && inState <= 0.65 && !this.IsTouchingGround(scriptInterface) {
    let player: ref<PlayerPuppet> = scriptInterface.executionOwner as PlayerPuppet;
    if IsDefined(player) && IsDefined(player.aerialSlideFireMod) {
      stateContext.SetPermanentBoolParameter(n"AerialSlideAirSilent", true, true);
      SlideEvents.StopSlideSoundEffect(scriptInterface);
    }
  }
}
