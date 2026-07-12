import 'package:flutter/material.dart';

class CertMeta {
  final String label;
  final String shortLabel;
  final String numberHint;
  final RegExp? numberRegex;
  final String verifyUrl;
  final String legalNote;
  final IconData icon;
  final Color color;

  const CertMeta({
    required this.label,
    required this.shortLabel,
    required this.numberHint,
    this.numberRegex,
    this.verifyUrl = '',
    required this.legalNote,
    required this.icon,
    required this.color,
  });
}

/// Display metadata keyed by cert_type (DB value).
final kCertMeta = <String, CertMeta>{
  'gas_safe': CertMeta(
    label: 'Gas Safe Register',
    shortLabel: 'Gas Safe',
    numberHint: '6-digit number (e.g. 123456)',
    numberRegex: RegExp(r'^\d{6}$'),
    verifyUrl: 'https://www.gassaferegister.co.uk/find-an-engineer/',
    legalNote: 'Required by Gas Safety (Installation and Use) Regulations 1998. '
        'It is a criminal offence to carry out gas work without Gas Safe registration.',
    icon: Icons.local_fire_department_outlined,
    color: Color(0xFFF97316),
  ),
  'niceic': CertMeta(
    label: 'NICEIC Membership',
    shortLabel: 'NICEIC',
    numberHint: 'Membership number (e.g. NIC12345)',
    verifyUrl: 'https://www.niceic.com/find-a-contractor',
    legalNote: 'Required for notifiable electrical work under Part P of the Building Regulations. '
        'NAPIT membership is also accepted.',
    icon: Icons.bolt_outlined,
    color: Color(0xFF3B82F6),
  ),
  'napit': CertMeta(
    label: 'NAPIT Membership',
    shortLabel: 'NAPIT',
    numberHint: 'Membership number',
    verifyUrl: 'https://www.napit.org.uk/find-a-member/',
    legalNote: 'Accepted alternative to NICEIC for Part P electrical work.',
    icon: Icons.bolt_outlined,
    color: Color(0xFF3B82F6),
  ),
  'oftec': CertMeta(
    label: 'OFTEC Registration',
    shortLabel: 'OFTEC',
    numberHint: 'Registration number (e.g. OFT123456)',
    verifyUrl: 'https://www.oftec.org/consumers/find-a-technician',
    legalNote: 'Required for installation and commissioning of oil-fired heating appliances.',
    icon: Icons.water_drop_outlined,
    color: Color(0xFF8B5CF6),
  ),
  'g3': CertMeta(
    label: 'G3 Unvented Hot Water',
    shortLabel: 'G3 Cert',
    numberHint: 'Certificate or registration number',
    legalNote: 'Required for unvented hot water system installation under Building Regulations Part G3.',
    icon: Icons.heat_pump_outlined,
    color: Color(0xFF06B6D4),
  ),
  'public_liability': CertMeta(
    label: 'Public Liability Insurance',
    shortLabel: 'Insurance',
    numberHint: 'Policy number',
    legalNote: 'Minimum £1,000,000 cover required under Abode Contractor Terms of Service (clause 3.1).',
    icon: Icons.shield_outlined,
    color: Color(0xFF22C55E),
  ),
};

/// Returns cert_type keys required for the given work types.
/// For electrical: returns 'niceic' (niceic OR napit satisfies it — checked in [certSatisfied]).
List<String> requiredCertsForWorkTypes(List<String> workTypes) {
  final required = <String>{};
  for (final wt in workTypes) {
    final l = wt.toLowerCase();
    if (l.contains('gas') || l.contains('boiler') || l.contains('heating')) {
      required.add('gas_safe');
    }
    if (l.contains('electric')) {
      required.add('niceic');
    }
    if (l.contains('oil')) {
      required.add('oftec');
    }
    if (l.contains('unvented') || l.contains('hot water')) {
      required.add('g3');
    }
  }
  return required.toList();
}

/// Whether the contractor's verified certs satisfy a given cert requirement.
/// For 'niceic': either niceic or napit is acceptable.
bool certSatisfied(String certType, List<String> verifiedCertTypes) {
  if (certType == 'niceic') {
    return verifiedCertTypes.contains('niceic') || verifiedCertTypes.contains('napit');
  }
  return verifiedCertTypes.contains(certType);
}
