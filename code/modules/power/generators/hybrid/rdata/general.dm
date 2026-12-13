#define ALARM_COOLDOWN 5

/obj/machinery/reactor_monitor/general
	name = "general stats monitor"
	program_overlay = "warnings"
	var/last_alarm_1 = 0
	var/last_alarm_2 = 0
	var/last_alarm_3 = 0

/obj/machinery/reactor_monitor/general/Initialize()
	. = ..()
	rcontrol.announcement_monitors += src

/obj/machinery/reactor_monitor/general/physical_attack_hand(user)
	. = ..()
	tgui_interact(user)

/obj/machinery/reactor_monitor/general/tgui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "GeneralReactorMonitor", "Reactor Monitoring")
		ui.open()
		ui.set_autoupdate(1)

/obj/machinery/reactor_monitor/general/tgui_data(mob/user)
	var/obj/machinery/reactor_control_node/cnode = reactor_components["control_node"]
	if(cnode && !cnode.check_controllability())
		return get_inoperable_data()
	return get_operable_data()

/obj/machinery/reactor_monitor/general/proc/get_operable_data()
	var/obj/machinery/power/hybrid_reactor/rcore = reactor_components["core"]
	var/datum/gas_mixture/core_air = rcore.containment_field
	var/list/data = list(
		"alarmlist" = assemble_tgui_alarm_list(),
		"gases" = assemble_tgui_gas_list(core_air),
		"total_gas" = core_air.total_moles,
		"power_load" = (rcontrol.generator1?.last_load + rcontrol.generator2?.last_load),
		"thermal_load" = (rcontrol.turbine1?.kin_total + rcontrol.turbine2?.kin_total),
		"thermal_power" = rcore.radiative_heat_loss,
		"energy_rate" = round(rcore.energy_rate_lerp, 0.01),
		"xray_flux" = round(rcore.xray_flux, 0.01),
		"radiation" = round(rcore.last_radiation * 0.01),
		"chamber_mass" = core_air.get_mass(),
		"chamber_temperature" = core_air.temperature,
		"containment_consumption" = round(rcore.field_power_consumption),
		"containment_temperature" = round(rcore.shield_temperature),
		"containment_charge" = round(rcore.field_battery_charge / MAX_MAGNET_CHARGE * 100, 0.1),
		"containment_volume" = round(rcore.containment_field.volume / 1000, 0.1),
		"moderator_position" = rcore.moderator_position,
		"reflector_position" = rcore.reflector_position
	)
	return data

/obj/machinery/reactor_monitor/general/proc/get_inoperable_data() // assume worst possible conditions
	var/obj/machinery/power/hybrid_reactor/rcore = reactor_components["core"]
	var/datum/gas_mixture/core_air = rcore.containment_field
	var/list/data = list(
		"alarmlist" = assemble_tgui_alarm_list(),
		"gases" = assemble_tgui_gas_list(core_air),
		"total_gas" = core_air.total_moles,
		"power_load" = 999999999,
		"thermal_load" = 999999999,
		"thermal_power" = 999999999,
		"energy_rate" = 1000,
		"xray_flux" = 1000,
		"radiation" = 999999999,
		"chamber_temperature" = 99999999999999.9,
		"containment_consumption" = 999999999,
		"containment_temperature" = T100C,
		"containment_charge" = 0,
		"containment_volume" = 0,
		"moderator_position" = 0,
		"reflector_position" = 0
	)
	return data

/obj/machinery/reactor_monitor/general/proc/assemble_tgui_alarm_list()
	var/alarm_list = list()
	for(var/message in rcontrol.all_messages)
		var/mcolor = COLOR_BLUE_LIGHT
		var/is_bold = FALSE
		if(rcontrol.all_messages[message] == 2)
			mcolor = COLOR_RED
		else if(rcontrol.all_messages[message] == 3)
			mcolor = COLOR_RED
			is_bold = TRUE
		alarm_list += list(list("content" = message, "alarm_color" = mcolor, "is_bold" = is_bold))
	for(var/message in rcontrol.alarm_list)
		var/mcolor = COLOR_BLUE_LIGHT
		var/is_bold = FALSE
		if(rcontrol.alarm_list[message] == 2)
			mcolor = COLOR_RED
		else if(rcontrol.alarm_list[message] == 3)
			mcolor = COLOR_RED
			is_bold = TRUE
		alarm_list += list(list("content" = message, "alarm_color" = mcolor, "is_bold" = is_bold))
	for(var/message in rcontrol.trip_list)
		alarm_list += list(list("content" = message, "alarm_color" = COLOR_RED, "is_bold" = TRUE))
	return alarm_list

/obj/machinery/reactor_monitor/general/proc/assemble_tgui_gas_list(datum/gas_mixture/core_air)
	var/gas_list = list()
	for(var/g in core_air.gas)
		var/decl/material/mat = GET_DECL(g)
		gas_list += list(list("name" = mat.name, "color" = mat.color, "amount" = core_air.gas[g]))
	return gas_list

/obj/machinery/reactor_monitor/general/examine(mob/user)
	. = ..()
	var/obj/machinery/power/hybrid_reactor/reactor = reactor_components["core"]
	print_atmos_analysis(user, get_chamber_analysis(reactor.containment_field))

/obj/machinery/reactor_monitor/general/proc/get_chamber_analysis(datum/gas_mixture/mixture)
	. = list()
	. += "Results of the analysis of the chamber interior:"

	if(mixture)
		var/total_moles = mixture.total_moles
		if (total_moles>0)
			for(var/mix in mixture.gas)
				var/percentage = round(mixture.gas[mix]/total_moles * 100, 0.01)
				if(!percentage)
					continue
				var/decl/material/mat = GET_DECL(mix)
				. += "[capitalize(mat.gas_name)]: [round(mixture.gas[mix] * mat.molar_mass * 1000, 0.1)]g | [round(mixture.gas[mix] * mat.molar_volume)]ml | [percentage]%"
			var/totalGas_add_string = "Total mass: [round(mixture.get_mass()*1000, 0.001)]g"
			. += "[totalGas_add_string]"
			return
	return "<span class='warning'>The chamber has no gases!</span>"

/obj/machinery/reactor_monitor/general/proc/chat_report(message, urgency)
	switch(urgency)
		if(1)
			loc.visible_message("[src] declares: [SPAN_NOTICE(message)].")
			if(last_alarm_1 + ALARM_COOLDOWN < world.time)
				playsound(src, 'sound/effects/alarms/ann_soft.ogg', 60, 0)
				last_alarm_1 = world.time
		if(2)
			loc.visible_message("[src] beeps: [SPAN_WARNING(message)].")
			if(last_alarm_2 + ALARM_COOLDOWN < world.time)
				playsound(src, 'sound/effects/alarms/ann_med.ogg', 60, 0)
				last_alarm_2 = world.time
		if(3)
			loc.visible_message("[src] buzzes: [SPAN_DANGER(message)]!")
			if(last_alarm_3 + ALARM_COOLDOWN < world.time)
				playsound(src, 'sound/effects/alarms/ann_crit.ogg', 60, 0)
				last_alarm_3 = world.time

/obj/machinery/reactor_monitor/containment
	name = "containment monitoring computer"
	program_overlay = "containment"

/obj/machinery/reactor_monitor/containment/ui_interact(mob/user, ui_key, datum/nanoui/ui, force_open, datum/nanoui/master_ui, datum/topic_state/state)
	var/obj/machinery/power/hybrid_reactor/rcore = reactor_components["core"]
	data["var1"] = "CONTAINMENT MONITORING:"
	data["var2"] = "Power Consumption: [watts_to_text(rcore.field_power_consumption)]."
	data["var3"] = "Shield Temperature: [round(rcore.shield_temperature)]K."
	data["var4"] = "Shield Battery Charge: 100%"
	ui = SSnano.try_update_ui(user, src, ui_key, ui, data, force_open)
	if(!ui)
		ui = new(user, src, ui_key, "reactor_monitor.tmpl", "Digital Monitor", 450, 270)
		ui.set_initial_data(data)
		ui.open()
		ui.set_auto_update(TRUE)