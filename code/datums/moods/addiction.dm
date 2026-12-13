/datum/mood/addiction
	name = "Alcohol Addiction"
	init_chance = 25
	randomgive = TRUE
	difficulty = MOOD_DIFFICULTY_HARD
	var/last_hit = 0
	var/severity = 1 // a divisor on how often we want to hit
	var/reagent_name = "alcohol" // plural
	var/reagent_type = /decl/material/liquid/ethanol
	var/reagent_normal_dose = 200 // how much we need to satisfy addiction

/datum/mood/addiction/New(mob/living/carbon/human/H)
	. = ..()
	last_hit = world.time

#define DEFAULT_HIT_INTERVAL 40 MINUTES
/datum/mood/addiction/affect()
	if(!..())
		return
	for(var/reagent_path in holder.bloodstr.reagent_volumes)
		if(!ispath(reagent_path, reagent_type))
			continue
		var/amount = holder.bloodstr.reagent_volumes[reagent_path]
		if(amount > reagent_normal_dose)
			last_hit = world.time
			return
	var/obj/item/organ/internal/stomach/S = GET_INTERNAL_ORGAN(holder, BP_STOMACH)
	if(S)
		for(var/reagent_path in S.ingested.reagent_volumes)
			if(!ispath(reagent_path, reagent_type))
				continue
			var/amount = S.ingested.reagent_volumes[reagent_path]
			if(amount > reagent_normal_dose)
				last_hit = world.time
				return
	var/hit_interval = DEFAULT_HIT_INTERVAL/severity
	if(last_hit + hit_interval > world.time)
		return
	var/time_since_overdue = world.time - (last_hit + hit_interval)
	switch(time_since_overdue)
		if(0 to 10 MINUTES)
			var/list/possible_messages = list(
				"You'd really like some [reagent_name] right now...",
				"Won't it be nice to have some [reagent_name]?",
				"The thought of having some [reagent_name] scratches the back of your mind."
			)
			to_chat_cooldown(holder, SPAN_ERP(pick(possible_messages)), "addiction", 1 MINUTE)
		if(10 MINUTES to INFINITY)
			handle_withdrawal_special()
			var/list/possible_messages = list(
				"You need some [reagent_name] RIGHT NOW!",
				"You need [reagent_name]!",
				"You can't live without [reagent_name]!"
			)
			to_chat_cooldown(holder, SPAN_DANGER(pick(possible_messages)), "addiction", 1 MINUTE)
#undef DEFAULT_HIT_INTERVAL

/datum/mood/addiction/proc/handle_withdrawal_special()
	SET_STATUS_MAX(holder, STAT_BLURRY, 20)
	if(prob(1))
		holder.seizure()
	return

/datum/mood/addiction/nicotine
	name = "Nicotine Addiction"
	severity = 4
	reagent_name = "nicotine"
	reagent_type = /decl/material/liquid/nicotine
	reagent_normal_dose = 0.1

/datum/mood/addiction/nicotine/handle_withdrawal_special()
	SET_STATUS_MAX(holder, STAT_JITTER, 20)
	SET_STATUS_MAX(holder, STAT_STUTTER, 20)

/datum/mood/addiction/caffeine
	name = "Caffeine Addiction"
	severity = 2
	reagent_name = "coffee"
	reagent_type = /decl/material/liquid/drink/coffee
	reagent_normal_dose = 150

/datum/mood/addiction/caffeine/handle_withdrawal_special()
	SET_STATUS_MAX(holder, STAT_DROWSY, 20)

/datum/mood/addiction/opioid
	name = "Opioid Addiction"
	severity = 2
	reagent_name = "opioids"
	reagent_type = /decl/material/liquid/opium
	reagent_normal_dose = 0.5

/datum/mood/addiction/opioid/handle_withdrawal_special()
	SET_STATUS_MAX(holder, STAT_JITTER, 20)
	SET_STATUS_MAX(holder, STAT_STUTTER, 20)
	SET_STATUS_MAX(holder, STAT_BLURRY, 20)