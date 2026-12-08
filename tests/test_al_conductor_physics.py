from __future__ import annotations

import math
import sys
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))
sys.path.insert(0, str(ROOT / "tools" / "component_tests"))

from test_Al_Conductor_1100 import conductivity_integral, k_al_1100


def test_integrated_nist_fit_fixed_benchmark():
    integral = conductivity_integral(300, 100)
    assert integral*0.0002 == pytest.approx(8.745434234628052, rel=2e-9)
    assert conductivity_integral(100, 300) == -integral
    assert conductivity_integral(200, 200) == 0
    midpoint = k_al_1100(200)*200
    assert abs(midpoint - integral)/integral < 0.02
    assert abs(midpoint - integral)/integral > 0.01


@pytest.mark.parametrize("lo,hi,endpoint", [(0, 4, 4), (300, 800, 300)])
def test_endpoint_extensions_are_finite_positive(lo, hi, endpoint):
    assert conductivity_integral(hi, lo) == pytest.approx((hi - lo)*k_al_1100(endpoint))
    assert k_al_1100(lo) > 0
    assert k_al_1100(hi) > 0


@pytest.mark.parametrize("bad", [math.nan, math.inf, -math.inf])
def test_nonfinite_temperature_rejected(bad):
    with pytest.raises(ValueError):
        k_al_1100(bad)
    with pytest.raises(ValueError):
        conductivity_integral(100, bad)
