import 'package:flutter_test/flutter_test.dart';
import 'package:rcl_mobile/core/session.dart';

/// Mechanical update-380 – which machinery it is, in words (the web's test/machinery-kind.test.js, the same cases).
void main() {
  test('the Type, and the name when it says more; the same words never twice', () {
    String k(String t, String n) => machineKind({'id': 'X-1', 'type': t, 'name': n});
    expect([k('CRANE', '50 MT CRANE'), k('EXCAVATOR', 'Tata 210'), k('JCB', 'JCB 3DX'), k('HYDRA', 'Hydra'), k('GROOVE CUTTING MACHINE', 'GROOVE CUTTING'), k('TM', 'Transit Mixer'), k('CRANE', ''), k('', 'Farana'), k('DG', 'X-1'), k('CAR', 'CARGO')],
        ['50 MT CRANE', 'EXCAVATOR – Tata 210', 'JCB 3DX', 'HYDRA', 'GROOVE CUTTING MACHINE', 'TM – Transit Mixer', 'CRANE', 'Farana', 'DG', 'CAR – CARGO']);
    expect(machineKind(null), '');
  });
}
