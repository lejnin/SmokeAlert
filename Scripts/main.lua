local triggerBuff = 'Густой дым'

local SmokeAlertText, ChangeModeButton, SmokeEffectTexture

local effectConfig = {}
local activeSmokeBuffs = {}

local addonName = common.GetAddonName()
local testTimer = 2

local effects = {}
effects[1] = 'затемнение'
effects[2] = 'текст'
effects[3] = 'текст + затемнение'

local function SaveConfig()
    SetConfig({ effectType = effectConfig.effectType, fade = effectConfig.fade })
end

local function PrepareTextures()
    SmokeAlertText = mainForm:GetChildUnchecked("SmokeAlertText", false)
    SmokeEffectTexture = mainForm:GetChildUnchecked("Smoke", false)
    ChangeModeButton = mainForm:GetChildUnchecked("ChangeModeButton", false)

    SmokeAlertText:Show(false)
    SmokeEffectTexture:Show(false)
    ChangeModeButton:Show(false)
end

local function AlarmOn()
    if effectConfig.effectType == 1 or effectConfig.effectType == 3 then
        SmokeEffectTexture:Show(true)
    end

    if effectConfig.effectType == 2 or effectConfig.effectType == 3 then
        SmokeAlertText:Show(true)
    end
end

local function AlarmOff()
    SmokeAlertText:Show(false)
    SmokeEffectTexture:Show(false)
end

local function OnEventSecondTimer()
    testTimer = testTimer - 1

    if testTimer > 0 then
        return
    end

    testTimer = 3
    AlarmOff()
    common.UnRegisterEventHandler(OnEventSecondTimer, 'EVENT_SECOND_TIMER')
end

local function ShowEffectsForFewSeconds()
    AlarmOff()
    testTimer = 3
    AlarmOn()

    common.RegisterEventHandler(OnEventSecondTimer, 'EVENT_SECOND_TIMER')
end

local function OnClickButton()
    if DnD:IsDragging() then
        return
    end

    local nextEffect = effectConfig.effectType + 1
    if effects[nextEffect] == nil then
        nextEffect = 1
    end

    effectConfig.effectType = nextEffect
    userMods.SendSelfChatMessage(userMods.ToWString('SA: Оповещение: ' .. effects[nextEffect]), "notice")
    SaveConfig()
    ShowEffectsForFewSeconds()
end

local function OnRightClickButton()
    if DnD:IsDragging() then
        return
    end

    local nextFadeStep = effectConfig.fade + 0.1
    if nextFadeStep > 1 then
        nextFadeStep = 0.1
    end

    effectConfig.fade = nextFadeStep
    SmokeEffectTexture:SetFade(effectConfig.fade)
    userMods.SendSelfChatMessage(userMods.ToWString('SA: Прозрачность затемнения: ' .. tostring(nextFadeStep)), "notice")
    SaveConfig()
    ShowEffectsForFewSeconds()
end

local function OnAoPanelClickButton(params)
    if params.sender ~= nil and params.sender ~= addonName then
        return
    end

    OnClickButton()
end

local function OnAoPanelRightClickButton(params)
    if params.sender ~= nil and params.sender ~= addonName then
        return
    end

    OnRightClickButton()
end

local function OnAoPanelStart()
    local SetVal = { val = userMods.ToWString("SA") }
    local params = { header = SetVal, ptype = "button", size = 35 }
    common.SendEvent("AOPANEL_SEND_ADDON", {
        name = addonName, sysName = addonName, param = params
    })

    common.RegisterEventHandler(OnAoPanelClickButton, 'AOPANEL_BUTTON_LEFT_CLICK')
    common.RegisterEventHandler(OnAoPanelRightClickButton, 'AOPANEL_BUTTON_RIGHT_CLICK')

    ChangeModeButton:Show(false)
end

local function SetConfigButton()
    ChangeModeButton:Show(true)

    DnD.Init(ChangeModeButton, nil, true)

    common.RegisterReactionHandler(OnClickButton, 'EVENT_ON_CONFIG_BUTTON_CLICK')
    common.RegisterReactionHandler(OnRightClickButton, 'EVENT_ON_CONFIG_BUTTON_RIGHT_CLICK')

    common.RegisterEventHandler(OnAoPanelStart, 'AOPANEL_START')
end

local function LoadConfig()
    effectConfig = userMods.GetGlobalConfigSection(addonName) or effectConfig;

    if effectConfig ~= nil then
        if effectConfig.effectType == nil or effects[effectConfig.effectType] == nil then
            effectConfig.effectType = 3
        end

        if effectConfig.fade == nil then
            effectConfig.fade = 0.5
        end
    end

    SmokeEffectTexture:SetFade(effectConfig.fade)
end

local function OnEventBuffAdded(params)
    if not params.buffName or userMods.FromWString(params.buffName) ~= triggerBuff then
        return
    end

    local buffId = params.buffId
    local buffInfo = buffId and object.GetBuffInfo(buffId, false)
    local casterId = buffInfo and buffInfo.producer and buffInfo.producer.casterId
    if not casterId or not object.IsEnemy(casterId) then
        return
    end

    activeSmokeBuffs[buffId] = true
    AlarmOn()
end

local function OnEventBuffRemoved(params)
    local buffId = params.buffId
    if not activeSmokeBuffs[buffId] then
        return
    end

    activeSmokeBuffs[buffId] = nil
    if next(activeSmokeBuffs) == nil then
        AlarmOff()
    end
end

local function OnEventAvatarCreated()
    activeSmokeBuffs = {}
    PrepareTextures()
    SetConfigButton()
    LoadConfig()

    common.RegisterEventHandler(OnEventBuffAdded, "EVENT_OBJECT_BUFF_ADDED", { objectId = avatar.GetId() })
    common.RegisterEventHandler(OnEventBuffRemoved, "EVENT_OBJECT_BUFF_REMOVED", { objectId = avatar.GetId() })
end

local function Init()
    if avatar and avatar.IsExist() then
        OnEventAvatarCreated()
    else
        common.RegisterEventHandler(OnEventAvatarCreated, "EVENT_AVATAR_CREATED")
    end
end

Init()
