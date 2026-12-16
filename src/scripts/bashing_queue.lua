-- Local integration; the installed Bashing module remains unchanged.
keneanung = keneanung or {}
keneanung.localBashing = keneanung.localBashing or {}
local integration = keneanung.localBashing
-- On recompilation, preserve the running integration; it is replaced on profile load.
if integration.installedFor and keneanung.bashing
  and integration.installedFor == keneanung.bashing.systems then return end

local function installSystem()
  local b = keneanung.bashing
  local adapter = keneanung.queue and keneanung.queue.qemistryAdapter
  if not (b and b.systems and adapter and QeM and adapter.cancelOwner) then return end
  if integration.installedFor == b.systems then return end
  local BALANCE_ATTACK_RESET_DELAYS = {0, 0.1, 0.2, 0.5}
  local cancelBalanceAttackRetry, cancelBalanceAttackReset, markBalanceAttackUsed, noteBalanceAttackRetry
  local recordAttackCommand = b.recordAttackCommand
  local refreshAttackAliases = b.refreshAttackAliases
  local continuation
  local function cancelContinuation()
    if continuation then killTrigger(continuation) end
    continuation = nil
  end
  local function continueAfterPrompt(system)
    if continuation then return end
    -- Action output can change the next alias before the server runs it again.
    continuation = tempPromptTrigger(function()
      cancelContinuation()
      if b.configuration.system == "qemistry" then system.doAttack() end
    end)
  end
  local function clearQueue()
    -- Drop the local backlog before clearing the server queue: never pulse stale attacks.
    cancelBalanceAttackRetry()
    cancelContinuation()
    adapter.cancelOwner("bashing")
  end
  local function replaceQueue(command)
    clearQueue()
    adapter.add("freestand", command, nil, "bashing")
  end
cancelBalanceAttackRetry = function()
  if keneanung.bashing.balanceAttackRetryTimer then
    killTimer(keneanung.bashing.balanceAttackRetryTimer)
    keneanung.bashing.balanceAttackRetryTimer = nil
  end
end

cancelBalanceAttackReset = function()
  if keneanung.bashing.balanceAttackResetTimer then
    killTimer(keneanung.bashing.balanceAttackResetTimer)
    keneanung.bashing.balanceAttackResetTimer = nil
  end
  cancelBalanceAttackRetry()
  keneanung.bashing.usedBalanceAttack = false
  keneanung.bashing.balanceAttackRetryAttempt = 0
end

markBalanceAttackUsed = function()
  local delayIndex = math.min(keneanung.bashing.balanceAttackRetryAttempt + 1, #BALANCE_ATTACK_RESET_DELAYS)
  local delay = BALANCE_ATTACK_RESET_DELAYS[delayIndex]

  if keneanung.bashing.balanceAttackResetTimer then
    killTimer(keneanung.bashing.balanceAttackResetTimer)
  end

  keneanung.bashing.usedBalanceAttack = true
  keneanung.bashing.balanceAttackResetTimer = tempTimer(delay, function()
    keneanung.bashing.balanceAttackResetTimer = nil
    keneanung.bashing.usedBalanceAttack = false
    keneanung.bashing.balanceAttackRetryAttempt = 0
  end)
end

noteBalanceAttackRetry = function()
  if not keneanung.bashing.usedBalanceAttack then
    return false
  end

  keneanung.bashing.balanceAttackRetryAttempt = math.min(
    keneanung.bashing.balanceAttackRetryAttempt + 1,
    #BALANCE_ATTACK_RESET_DELAYS - 1
  )
  markBalanceAttackUsed()
  return true
end

local scheduleBalanceAttackRetry = function(callback)
  if not callback then
    return false
  end

  local delayIndex = math.min(keneanung.bashing.balanceAttackRetryAttempt + 1, #BALANCE_ATTACK_RESET_DELAYS)
  local delay = BALANCE_ATTACK_RESET_DELAYS[delayIndex]

  cancelBalanceAttackRetry()
  keneanung.bashing.balanceAttackRetryTimer = tempTimer(delay, function()
    keneanung.bashing.balanceAttackRetryTimer = nil

    if keneanung.bashing.attacking == 0 or not keneanung.bashing.configuration.enabled then
      return
    end

    callback()
  end)

  return true
end

keneanung.bashing.systems.qemistry = {

  firstAttack = false,

  startAttack = function()
    timeframe("keneanung.bashing.systems.qemistry.firstAttack", {0, true}, {1, false})
    keneanung.bashing.systems.qemistry.doAttack()
  end,

  doAttack = function()
    if keneanung.bashing.attacking > 0 and keneanung.bashing.configuration.enabled then
      local attacks = b.localAttackStrategies
      if attacks and attacks.canQueueAttack and not attacks.canQueueAttack() then return false end

      if keneanung.bashing.usedBalanceAttack and not keneanung.bashing.systems.qemistry.firstAttack then
        recordAttackCommand()
        noteBalanceAttackRetry()
        scheduleBalanceAttackRetry(keneanung.bashing.systems.qemistry.doAttack)
        return true
      end

      cancelBalanceAttackRetry()
      enableTrigger(keneanung.bashing.systems.qemistry.queueTrigger)
      refreshAttackAliases()
      adapter.add("freestand", "keneanungki", nil, "bashing")

      keneanung.bashing.balanceAttackRetryAttempt = 0
      markBalanceAttackUsed()
    end
  end,

  stopAttack = function()
    disableTrigger(keneanung.bashing.systems.qemistry.queueTrigger)
    clearQueue()
  end,

  flee = function(command, options, continuing)
    if not continuing then
      raiseEvent("keneanung.bashing.fleeing")
      keneanung.bashing.systems.qemistry.stopAttack()
    end
    if not command then return end
    if options and options.immediate then
      local vitals = gmcp.Char and gmcp.Char.Vitals or {}
      if tostring(vitals.bal) == "1" and tostring(vitals.eq) == "1" then
        send(command, false)
      end
      return
    end
    adapter.add("freestand", command, nil, "bashing")
  end,

  warnFlee = function(avg)
    echo("Better run or get ready to die!")
  end,

  notifyFlee = function(avg)
    echo("Running as you have not enough health left.")
  end,

  handleShield = function()
    if b.setShield then b.setShield(true) else b.shield = true end
    if keneanung.bashing.configuration[gmcp.Char.Status.class].autoraze then
      refreshAttackAliases()
      replaceQueue("keneanungra")
    end
  end,

  brokeShield = function()
    if b.setShield then b.setShield(false) end
    clearQueue()
    refreshAttackAliases()
    adapter.add("freestand", "keneanungki", nil, "bashing")
  end,

  setup = function()
    keneanung.bashing.systems.qemistry.queueTrigger = tempRegexTrigger("^\\[System\\]: Running queued freestand command: (KENEANUNGKI|KENEANUNGRA)$",
      function()
      local system = keneanung.bashing.systems[keneanung.bashing.configuration.system]
      if matches[2] == "KENEANUNGKI" then
        keneanung.bashing.recordAttackCommand()
      end
      keneanung.bashing.attacks = keneanung.bashing.attacks + 1
      -- Neutralize attack when HP is unavailable to avoid lowering the average
      if not (gmcp and gmcp.Char and gmcp.Char.Vitals and gmcp.Char.Vitals.hp) then
        local prevAttacks = math.max(keneanung.bashing.attacks - 1, 0)
        if prevAttacks > 0 then
          local prevAvg = keneanung.bashing.damage / prevAttacks
          keneanung.bashing.damage = keneanung.bashing.damage + prevAvg
        end
      end
      local avgDmg = keneanung.bashing.damage / keneanung.bashing.attacks
      local avgHeal = keneanung.bashing.healing / keneanung.bashing.attacks

      local estimatedDmg = avgDmg * 2 - avgHeal

      local fleeat = keneanung.bashing.calcFleeValue(keneanung.bashing.configuration.fleeing)

      local warnat = keneanung.bashing.calcFleeValue(keneanung.bashing.configuration.warning)
      local fled = keneanung.bashing.evaluateFlee(estimatedDmg, system)
      if not fled then
        if matches[2] == "KENEANUNGKI" then
          continueAfterPrompt(system)
        else
          local b = keneanung.bashing
          -- KENEANUNGRA ran the user's configured shield breaker.
          if b.setShield then b.setShield(false) else b.shield = false end
          continueAfterPrompt(system)
        end
      end
      end)
    disableTrigger(keneanung.bashing.systems.qemistry.queueTrigger)
  end,

  teardown = function()
    cancelContinuation()
    if keneanung.bashing.systems.qemistry.queueTrigger then
      killTrigger(keneanung.bashing.systems.qemistry.queueTrigger)
    end
  end,

  pause = function()
    cancelContinuation()
    disableTrigger(keneanung.bashing.systems.qemistry.queueTrigger)
  end,

  unpause = function()
    keneanung.bashing.systems.qemistry.startAttack()
  end

}

  integration.installedFor = b.systems
  if b.configuration.system == "qemistry" then b.setSystem("qemistry") end
end

registerNamedEventHandler("achaea-bashing-queue", "loaded", "keneanung.bashing.loaded", installSystem)
registerNamedEventHandler("achaea-bashing-queue", "profile", "sysLoadEvent", installSystem)
registerNamedEventHandler("achaea-bashing-queue", "adapter", "keneanung.queue.qemistry.ready", installSystem)
installSystem()
