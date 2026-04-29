// Muscle group label lookup — maps muscle IDs to human-readable labels.

class MuscleInfo {
  final String id;
  final String label;
  const MuscleInfo({required this.id, required this.label});
}

/// Converts a raw muscle ID like 'biceps_brachii_l' → 'Biceps Brachii (L)'
String _fmt(String id) {
  final noSide = id.replaceAll(RegExp(r'_(l|r|back_l|back_r)$'), '');
  final side = id.endsWith('_r') || id.endsWith('_back_r')
      ? ' (R)'
      : id.endsWith('_l') || id.endsWith('_back_l')
      ? ' (L)'
      : '';
  final label = noSide
      .split('_')
      .map((w) => w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1))
      .join(' ');
  return '$label$side';
}

/// Map of muscle ID → MuscleInfo with a display label.
/// Falls back to auto-formatting the ID if not explicitly listed.
final Map<String, MuscleInfo> muscleById = _buildMap();

Map<String, MuscleInfo> _buildMap() {
  // Explicit overrides for cleaner labels
  const overrides = <String, String>{
    'cranium': 'Skull / Cranium',
    'cranium_back': 'Skull (Back)',
    'face': 'Face',
    'neck': 'Neck (Front)',
    'neck_back': 'Neck (Back)',
    'sternocleidomastoid_l': 'Sternocleidomastoid (L)',
    'sternocleidomastoid_r': 'Sternocleidomastoid (R)',
    'upper_trapezius': 'Upper Trapezius',
    'middle_trapezius': 'Middle Trapezius',
    'lower_trapezius': 'Lower Trapezius',
    'trapezius_l': 'Trapezius (L)',
    'trapezius_r': 'Trapezius (R)',
    'anterior_deltoid_l': 'Anterior Deltoid (L)',
    'anterior_deltoid_r': 'Anterior Deltoid (R)',
    'medial_deltoid_l': 'Medial Deltoid (L)',
    'medial_deltoid_r': 'Medial Deltoid (R)',
    'posterior_deltoid_l': 'Posterior Deltoid (L)',
    'posterior_deltoid_r': 'Posterior Deltoid (R)',
    'infraspinatus_l': 'Infraspinatus (L)',
    'infraspinatus_r': 'Infraspinatus (R)',
    'teres_minor_l': 'Teres Minor (L)',
    'teres_minor_r': 'Teres Minor (R)',
    'teres_major_l': 'Teres Major (L)',
    'teres_major_r': 'Teres Major (R)',
    'supraspinatus_l': 'Supraspinatus (L)',
    'supraspinatus_r': 'Supraspinatus (R)',
    'pectoralis_major_l': 'Pectoralis Major (L)',
    'pectoralis_major_r': 'Pectoralis Major (R)',
    'pectoralis_minor_l': 'Pectoralis Minor (L)',
    'pectoralis_minor_r': 'Pectoralis Minor (R)',
    'serratus_anterior_l': 'Serratus Anterior (L)',
    'serratus_anterior_r': 'Serratus Anterior (R)',
    'rhomboid_major_l': 'Rhomboid Major (L)',
    'rhomboid_major_r': 'Rhomboid Major (R)',
    'rhomboid_minor_l': 'Rhomboid Minor (L)',
    'rhomboid_minor_r': 'Rhomboid Minor (R)',
    'latissimus_dorsi_l': 'Latissimus Dorsi (L)',
    'latissimus_dorsi_r': 'Latissimus Dorsi (R)',
    'erector_spinae_l': 'Erector Spinae (L)',
    'erector_spinae_r': 'Erector Spinae (R)',
    'multifidus': 'Multifidus',
    'quadratus_lumborum_l': 'Quadratus Lumborum (L)',
    'quadratus_lumborum_r': 'Quadratus Lumborum (R)',
    'rectus_abdominis': 'Rectus Abdominis',
    'external_oblique_l': 'External Oblique (L)',
    'external_oblique_r': 'External Oblique (R)',
    'internal_oblique_l': 'Internal Oblique (L)',
    'internal_oblique_r': 'Internal Oblique (R)',
    'transverse_abdominis': 'Transverse Abdominis',
    'biceps_brachii_l': 'Biceps Brachii (L)',
    'biceps_brachii_r': 'Biceps Brachii (R)',
    'brachialis_l': 'Brachialis (L)',
    'brachialis_r': 'Brachialis (R)',
    'coracobrachialis_l': 'Coracobrachialis (L)',
    'coracobrachialis_r': 'Coracobrachialis (R)',
    'triceps_long_head_l': 'Triceps Long Head (L)',
    'triceps_long_head_r': 'Triceps Long Head (R)',
    'triceps_lateral_head_l': 'Triceps Lateral Head (L)',
    'triceps_lateral_head_r': 'Triceps Lateral Head (R)',
    'triceps_medial_head_l': 'Triceps Medial Head (L)',
    'triceps_medial_head_r': 'Triceps Medial Head (R)',
    'brachioradialis_l': 'Brachioradialis (L)',
    'brachioradialis_r': 'Brachioradialis (R)',
    'iliopsoas_l': 'Iliopsoas (L)',
    'iliopsoas_r': 'Iliopsoas (R)',
    'tensor_fasciae_latae_l': 'Tensor Fasciae Latae (L)',
    'tensor_fasciae_latae_r': 'Tensor Fasciae Latae (R)',
    'gluteus_maximus_l': 'Gluteus Maximus (L)',
    'gluteus_maximus_r': 'Gluteus Maximus (R)',
    'gluteus_medius_l': 'Gluteus Medius (L)',
    'gluteus_medius_r': 'Gluteus Medius (R)',
    'gluteus_minimus_l': 'Gluteus Minimus (L)',
    'gluteus_minimus_r': 'Gluteus Minimus (R)',
    'piriformis_l': 'Piriformis (L)',
    'piriformis_r': 'Piriformis (R)',
    'rectus_femoris_l': 'Rectus Femoris (L)',
    'rectus_femoris_r': 'Rectus Femoris (R)',
    'vastus_lateralis_l': 'Vastus Lateralis (L)',
    'vastus_lateralis_r': 'Vastus Lateralis (R)',
    'vastus_medialis_l': 'Vastus Medialis (L)',
    'vastus_medialis_r': 'Vastus Medialis (R)',
    'vastus_intermedius_l': 'Vastus Intermedius (L)',
    'vastus_intermedius_r': 'Vastus Intermedius (R)',
    'sartorius_l': 'Sartorius (L)',
    'sartorius_r': 'Sartorius (R)',
    'biceps_femoris_l': 'Biceps Femoris (L)',
    'biceps_femoris_r': 'Biceps Femoris (R)',
    'semitendinosus_l': 'Semitendinosus (L)',
    'semitendinosus_r': 'Semitendinosus (R)',
    'semimembranosus_l': 'Semimembranosus (L)',
    'semimembranosus_r': 'Semimembranosus (R)',
    'iliotibial_band_l': 'IT Band (L)',
    'iliotibial_band_r': 'IT Band (R)',
    'tibialis_anterior_l': 'Tibialis Anterior (L)',
    'tibialis_anterior_r': 'Tibialis Anterior (R)',
    'gastrocnemius_l': 'Gastrocnemius (L)',
    'gastrocnemius_r': 'Gastrocnemius (R)',
    'soleus_l': 'Soleus (L)',
    'soleus_r': 'Soleus (R)',
    'achilles_tendon_l': 'Achilles Tendon (L)',
    'achilles_tendon_r': 'Achilles Tendon (R)',
    'patella_l': 'Patella (L)',
    'patella_r': 'Patella (R)',
    'wrist_hand_l': 'Wrist / Hand (L)',
    'wrist_hand_r': 'Wrist / Hand (R)',
    'ankle_foot_l': 'Ankle / Foot (L)',
    'ankle_foot_r': 'Ankle / Foot (R)',
  };

  final map = <String, MuscleInfo>{};
  for (final entry in overrides.entries) {
    map[entry.key] = MuscleInfo(id: entry.key, label: entry.value);
  }
  return map;
}

/// Returns a display label for any muscle ID.
/// Uses the explicit map first, falls back to auto-formatting.
String muscleLabel(String id) => muscleById[id]?.label ?? _fmt(id);
