// Ported from shared/skills.ts in the attached source project.
const List<Map<String, dynamic>> mobileSkillCatalog = [
  {
    "id": "gk_cat_reflexes",
    "role": "GK",
    "category": "goalkeeping",
    "name": "Cat Reflexes",
    "description": "Lightning reaction speed on close-range shots and expanded diving reach.",
    "effect": "+14% Dive Reach",
    "affinity": [
      "defending",
      "pace"
    ]
  },
  {
    "id": "gk_sweeper_keeper",
    "role": "GK",
    "category": "goalkeeping",
    "name": "Sweeper Keeper",
    "description": "Quickly rushes out of the box to claim loose balls and through passes.",
    "effect": "+4.5m Sweep Range",
    "affinity": [
      "pace",
      "passing"
    ]
  },
  {
    "id": "gk_steel_hands",
    "role": "GK",
    "category": "goalkeeping",
    "name": "Steel Hands",
    "description": "Cushions thunderous strikes cleanly to minimize dangerous rebounds.",
    "effect": "-55% Parry Risk",
    "affinity": [
      "physical",
      "defending"
    ]
  },
  {
    "id": "gk_long_throw",
    "role": "GK",
    "category": "passing",
    "name": "Long Distribution",
    "description": "Launches rapid, pinpoint counter-attacking distributions upfield.",
    "effect": "+25% Pass Acc",
    "affinity": [
      "passing",
      "physical"
    ]
  },
  {
    "id": "gk_command_box",
    "role": "GK",
    "category": "physical",
    "name": "Command of Box",
    "description": "Dominates the 6-yard area on crosses, corners, and aerial balls.",
    "effect": "+12% Box Control",
    "affinity": [
      "physical",
      "defending"
    ]
  },
  {
    "id": "gk_penalty_stopper",
    "role": "GK",
    "category": "goalkeeping",
    "name": "Penalty Stopper",
    "description": "Superior lateral dive velocity on high-pressure close-range finishes.",
    "effect": "+16% Dive Speed",
    "affinity": [
      "defending",
      "physical"
    ]
  },
  {
    "id": "cb_wall",
    "role": "CB",
    "category": "defense",
    "name": "Defensive Wall",
    "description": "Elite standing tackle timing and clean dispossession success rate.",
    "effect": "+14% Tackle Win",
    "affinity": [
      "defending",
      "physical"
    ]
  },
  {
    "id": "cb_slide_master",
    "role": "CB",
    "category": "defense",
    "name": "Slide Tackle Master",
    "description": "Extended clean slide tackle reach while dramatically reducing foul risk.",
    "effect": "+0.3m Reach · -45% Foul",
    "affinity": [
      "defending",
      "pace"
    ]
  },
  {
    "id": "cb_aerial_fortress",
    "role": "CB",
    "category": "physical",
    "name": "Aerial Fortress",
    "description": "Commanding physical dominance in box duels and defensive clearances.",
    "effect": "+14% Shielding",
    "affinity": [
      "physical",
      "defending"
    ]
  },
  {
    "id": "cb_ball_playing",
    "role": "CB",
    "category": "passing",
    "name": "Ball-Playing CB",
    "description": "Threads calm, accurate long passes out from the back line.",
    "effect": "-30% Pass Error",
    "affinity": [
      "passing",
      "dribbling"
    ]
  },
  {
    "id": "cb_bruiser",
    "role": "CB",
    "category": "physical",
    "name": "Iron Bruiser",
    "description": "High endurance and physical resilience through heavy pressing.",
    "effect": "-26% Stamina Drain",
    "affinity": [
      "physical",
      "defending"
    ]
  },
  {
    "id": "cb_interceptor",
    "role": "CB",
    "category": "defense",
    "name": "Interceptor",
    "description": "Reads passing lanes early to snatch loose and deflected balls.",
    "effect": "+0.28m Cut Range",
    "affinity": [
      "defending",
      "pace"
    ]
  },
  {
    "id": "fb_whipped_cross",
    "role": "FB",
    "category": "passing",
    "name": "Whipped Cross",
    "description": "Delivers high-curl, pinpoint crosses and switches from the touchline.",
    "effect": "+35% Cross Curl",
    "affinity": [
      "passing",
      "dribbling"
    ]
  },
  {
    "id": "fb_overlap_turbo",
    "role": "FB",
    "category": "physical",
    "name": "Overlap Engine",
    "description": "Explosive touchline sprint pace with sustained late-game stamina.",
    "effect": "+7% Sprint · -20% Drain",
    "affinity": [
      "pace",
      "physical"
    ]
  },
  {
    "id": "fb_jockey_lock",
    "role": "FB",
    "category": "defense",
    "name": "Jockey Lockdown",
    "description": "Shuts down wingers 1v1 with tight marking and crisp standing tackles.",
    "effect": "+12% 1v1 Tackle",
    "affinity": [
      "defending",
      "pace"
    ]
  },
  {
    "id": "fb_slide_master",
    "role": "FB",
    "category": "defense",
    "name": "Touchline Slide",
    "description": "Clean recovery slides along the flanks with minimal foul penalty.",
    "effect": "+0.26m Slide · -40% Foul",
    "affinity": [
      "defending",
      "physical"
    ]
  },
  {
    "id": "fb_quick_recovery",
    "role": "FB",
    "category": "dribbling",
    "name": "Quick Recovery",
    "description": "Rapid agility and loose-ball pickup speed on defensive transitions.",
    "effect": "+6% Agility",
    "affinity": [
      "pace",
      "dribbling"
    ]
  },
  {
    "id": "fb_inverted_pass",
    "role": "FB",
    "category": "passing",
    "name": "Inverted Playmaker",
    "description": "Steps into midfield to thread sharp diagonal passes into central channels.",
    "effect": "-28% Pass Error",
    "affinity": [
      "passing",
      "dribbling"
    ]
  },
  {
    "id": "mid_deep_playmaker",
    "role": "MID_DEF",
    "category": "passing",
    "name": "Deep Playmaker",
    "description": "Orchestrates tempo with razor-sharp long passes and switches of play.",
    "effect": "-32% Pass Error",
    "affinity": [
      "passing",
      "dribbling"
    ]
  },
  {
    "id": "mid_engine",
    "role": "MID_DEF",
    "category": "physical",
    "name": "Relentless Engine",
    "description": "Box-to-box stamina machine that resists fatigue across 90 minutes.",
    "effect": "-30% Stamina Drain",
    "affinity": [
      "physical",
      "pace"
    ]
  },
  {
    "id": "mid_ball_winner",
    "role": "MID_DEF",
    "category": "defense",
    "name": "Midfield Destroyer",
    "description": "Breaks up opposition buildup with aggressive interceptions and steals.",
    "effect": "+13% Steal · +0.22m Cut",
    "affinity": [
      "defending",
      "physical"
    ]
  },
  {
    "id": "mid_tiki_taka",
    "role": "MID_DEF",
    "category": "passing",
    "name": "Tiki-Taka Maestro",
    "description": "Zippy one-touch short passes that slice through high pressing traps.",
    "effect": "+10% Pass Speed",
    "affinity": [
      "passing",
      "dribbling"
    ]
  },
  {
    "id": "mid_press_resistant",
    "role": "MID_DEF",
    "category": "dribbling",
    "name": "Press Resistant",
    "description": "Protects possession cleanly under heavy midfield challenges.",
    "effect": "-14% Dispossess",
    "affinity": [
      "dribbling",
      "physical"
    ]
  },
  {
    "id": "mid_long_ranger",
    "role": "MID_DEF",
    "category": "attack",
    "name": "Long Shot Cannon",
    "description": "Unleashes rising rockets from outside the penalty box.",
    "effect": "+11% Shot Power",
    "affinity": [
      "shooting",
      "physical"
    ]
  },
  {
    "id": "cam_incisive_through",
    "role": "MID_ATK",
    "category": "passing",
    "name": "Incisive Through",
    "description": "Splits defenses with perfectly weighted through balls into runner stride.",
    "effect": "-34% Through Error",
    "affinity": [
      "passing",
      "dribbling"
    ]
  },
  {
    "id": "cam_trivela_curl",
    "role": "MID_ATK",
    "category": "attack",
    "name": "Trivela Curl",
    "description": "Imparts heavy Magnus swerve on angled shots and curved passes.",
    "effect": "+42% Ball Curve",
    "affinity": [
      "shooting",
      "passing"
    ]
  },
  {
    "id": "cam_first_touch",
    "role": "MID_ATK",
    "category": "dribbling",
    "name": "Velvet First Touch",
    "description": "Magnets fast passes into stride with wider ball-reception radius.",
    "effect": "+0.26m Control Radius",
    "affinity": [
      "dribbling",
      "passing"
    ]
  },
  {
    "id": "cam_flair_dribble",
    "role": "MID_ATK",
    "category": "dribbling",
    "name": "Flair Dribbler",
    "description": "Tight close control and elusive body feints that dodge standing tackles.",
    "effect": "-16% Dispossess",
    "affinity": [
      "dribbling",
      "pace"
    ]
  },
  {
    "id": "cam_dead_ball",
    "role": "MID_ATK",
    "category": "attack",
    "name": "Dead-Ball Specialist",
    "description": "Pinpoint placement on edge-of-box curlers and set-piece strikes.",
    "effect": "-24% Shot Error",
    "affinity": [
      "shooting",
      "passing"
    ]
  },
  {
    "id": "cam_rapid_wing",
    "role": "MID_ATK",
    "category": "dribbling",
    "name": "Rapid Tempo",
    "description": "Maintains high sprint velocity while driving forward with the ball.",
    "effect": "+7% Sprint Speed",
    "affinity": [
      "pace",
      "dribbling"
    ]
  },
  {
    "id": "wg_speedster",
    "role": "WINGER",
    "category": "dribbling",
    "name": "Wing Speedster",
    "description": "Blistering top sprint speed to torch fullbacks down the flanks.",
    "effect": "+9% Top Sprint",
    "affinity": [
      "pace",
      "dribbling"
    ]
  },
  {
    "id": "wg_cut_inside_finesse",
    "role": "WINGER",
    "category": "attack",
    "name": "Cut-Inside Finesse",
    "description": "Signature curled far-post finishes with extreme Magnus bend.",
    "effect": "+48% Curve · -18% Err",
    "affinity": [
      "shooting",
      "dribbling"
    ]
  },
  {
    "id": "wg_elastic_dribble",
    "role": "WINGER",
    "category": "dribbling",
    "name": "Elastic Dribble",
    "description": "Glues the ball to feet during sharp cuts, resisting defender tackles.",
    "effect": "-18% Dispossess",
    "affinity": [
      "dribbling",
      "pace"
    ]
  },
  {
    "id": "wg_whipped_cross",
    "role": "WINGER",
    "category": "passing",
    "name": "Pinpoint Cutback",
    "description": "Fires crisp cutbacks and curling crosses right onto striker runs.",
    "effect": "-28% Pass Err · Curl",
    "affinity": [
      "passing",
      "pace"
    ]
  },
  {
    "id": "wg_first_step",
    "role": "WINGER",
    "category": "physical",
    "name": "Explosive First Step",
    "description": "Instant acceleration burst with reduced sprint stamina burn.",
    "effect": "+6% Pace · -18% Drain",
    "affinity": [
      "pace",
      "physical"
    ]
  },
  {
    "id": "wg_acrobatic_finish",
    "role": "WINGER",
    "category": "attack",
    "name": "Near-Post Finisher",
    "description": "Sharp accuracy when shooting at tight angles from the wing.",
    "effect": "-24% Shot Error",
    "affinity": [
      "shooting",
      "pace"
    ]
  },
  {
    "id": "st_clinical_finisher",
    "role": "STRIKER",
    "category": "attack",
    "name": "Clinical Finisher",
    "description": "Ice-cold accuracy into top & bottom corners with minimal shot error.",
    "effect": "-30% Shot Error",
    "affinity": [
      "shooting",
      "dribbling"
    ]
  },
  {
    "id": "st_power_shot",
    "role": "STRIKER",
    "category": "attack",
    "name": "Power Shot",
    "description": "Thunderous ball velocity that rattles the net and overwhelms keepers.",
    "effect": "+14% Shot Power",
    "affinity": [
      "shooting",
      "physical"
    ]
  },
  {
    "id": "st_finesse_curler",
    "role": "STRIKER",
    "category": "attack",
    "name": "Finesse Curler",
    "description": "Bends placed strikes cleanly around diving goalkeepers.",
    "effect": "+48% Shot Curve",
    "affinity": [
      "shooting",
      "passing"
    ]
  },
  {
    "id": "st_poacher",
    "role": "STRIKER",
    "category": "dribbling",
    "name": "Box Poacher",
    "description": "Instinctively pounces on rebounds and loose balls inside the box.",
    "effect": "+0.30m Pickup Range",
    "affinity": [
      "shooting",
      "pace"
    ]
  },
  {
    "id": "st_target_man",
    "role": "STRIKER",
    "category": "physical",
    "name": "Target Man",
    "description": "Holds off center-backs effortlessly with powerful shielding.",
    "effect": "-18% Dispossess",
    "affinity": [
      "physical",
      "shooting"
    ]
  },
  {
    "id": "st_counter_burst",
    "role": "STRIKER",
    "category": "dribbling",
    "name": "Counter-Attack Burst",
    "description": "Rapid off-the-shoulder sprint speed to beat high defensive lines.",
    "effect": "+8% Sprint Speed",
    "affinity": [
      "pace",
      "shooting"
    ]
  }
];
