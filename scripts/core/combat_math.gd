class_name CombatMath
extends RefCounted
## 피해/자원 정산 순수 정적 함수. docs/02 §3·5·6.

const MAX_SHIELD := 20
const MAX_ENERGY := 30
const MAX_FURY := 10
const HEAL_CAP_PER_TURN := 15
const FURY_MULTIPLIER := 1.5
const ENERGY_PER_BLOCK := 2
const EPS := 0.000001

const COMBO_LABELS := ["", "", "DOUBLE", "TRIPLE", "GREAT", "AMAZING"]


## base = N + R + max(0, Chain - 1)
static func base_damage(n: int, r: int, chain: int) -> int:
	return n + r + combo_bonus(chain)


static func combo_bonus(chain: int) -> int:
	return maxi(0, chain - 1)


## 1: "", 2: DOUBLE, 3: TRIPLE, 4: GREAT, 5: AMAZING, 6+: CRAZY
static func combo_label(chain: int) -> String:
	return "CRAZY" if chain >= 6 else COMBO_LABELS[maxi(chain, 0)]


static func raw_damage(base: float, passive_bonus: float, item_bonus: float, skill_damage: float,
		attack_buff: float, fury_active: bool) -> float:
	return (base + passive_bonus + item_bonus + skill_damage) * (1.0 + attack_buff) \
		* (FURY_MULTIPLIER if fury_active else 1.0)


## 30까지 100%, 30~60 60%, 60 초과 35%.
static func soft_cap(raw: float) -> float:
	return minf(raw, 30.0) + minf(maxf(raw - 30.0, 0.0), 30.0) * 0.6 + maxf(raw - 60.0, 0.0) * 0.35


## 소수 유지 후 한 번 내림 (부동소수 오차 보정 EPS).
static func final_damage(raw: float) -> int:
	return maxi(0, floori(soft_cap(raw) + EPS))


## 보호막 흡수 후 HP 피해. {absorbed, hp_damage}
static func apply_shield(final_dmg: int, shield: int) -> Dictionary:
	var absorbed := mini(shield, final_dmg)
	return {"absorbed": absorbed, "hp_damage": final_dmg - absorbed}


## 전체 정산. p 키: n, r, chain, passive_bonus, item_bonus, skill_damage, attack_buff, fury_active, target_shield
static func compute(p: Dictionary) -> Dictionary:
	var base := base_damage(p.get("n", 0), p.get("r", 0), p.get("chain", 0))
	var raw := raw_damage(base, p.get("passive_bonus", 0.0), p.get("item_bonus", 0.0),
		p.get("skill_damage", 0.0), p.get("attack_buff", 0.0), p.get("fury_active", false))
	var fin := final_damage(raw)
	var sh := apply_shield(fin, p.get("target_shield", 0))
	return {"base": base, "raw": raw, "soft": soft_cap(raw), "final": fin,
		"absorbed": sh.absorbed, "hp_damage": sh.hp_damage}


# ---------------------------------------------------------------- 패시브/아이템 보너스

## combo_bonus_per_step: start_combo부터 단계마다 per_step, 합계 max_bonus 상한.
static func combo_step_bonus(chain: int, start_combo: int, per_step: float, max_bonus: float) -> float:
	if chain < start_combo:
		return 0.0
	return minf((chain - start_combo + 1) * per_step, max_bonus)


# ---------------------------------------------------------------- 자원 상한

## 보호막 획득량 (현재 총량 기준 상한 20).
static func shield_gain(current: int, guard_blocks: int) -> int:
	return clampi(guard_blocks, 0, maxi(0, MAX_SHIELD - current))


## 회복량: 블록당 1, 턴당 15, 최대 HP 초과분 소멸.
static func heal_amount(hp: int, max_hp: int, vital_blocks: int) -> int:
	return clampi(mini(vital_blocks, HEAL_CAP_PER_TURN), 0, maxi(0, max_hp - hp))


## 반사 피해: floor(흡수량 × ratio), 최대 max.
static func reflect_damage(absorbed: int, ratio: float, max_reflect: int) -> int:
	return clampi(floori(absorbed * ratio + EPS), 0, max_reflect)


static func energy_after(energy: int, gain: int) -> int:
	return clampi(energy + gain, 0, MAX_ENERGY)


static func fury_after(fury: int, gain: int) -> int:
	return clampi(fury + gain, 0, MAX_FURY)
