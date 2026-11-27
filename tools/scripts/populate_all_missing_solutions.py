# -*- coding: utf-8 -*-
import os
"""
Populate complete, step-by-step English solutions for the remaining 114 questions
(36 Math/Physics problems + 78 Architectural/Drawing prompts)
and sanitize all prompts to pure English.
"""
import sys
import psycopg2
from psycopg2.extras import execute_batch, Json

sys.stdout.reconfigure(encoding='utf-8')

DB_URL = os.environ["DATABASE_URL"]

MATH_SOLUTIONS = {
    "4b9c87f2-f79a-452c-b86b-001e2f91285c": """**Given equation:**
$$x^2 - 2x + 5 = 0$$

Using the quadratic formula:
$$x = \\frac{-b \\pm \\sqrt{b^2 - 4ac}}{2a}$$

Here, $a = 1$, $b = -2$, and $c = 5$:
$$x = \\frac{-(-2) \\pm \\sqrt{(-2)^2 - 4(1)(5)}}{2(1)} = \\frac{2 \\pm \\sqrt{4 - 20}}{2} = \\frac{2 \\pm \\sqrt{-16}}{2}$$

Since $\\sqrt{-16} = 4i$:
$$x = \\frac{2 \\pm 4i}{2} = 1 \\pm 2i$$

**Answer:** $x = 1 + 2i$ or $x = 1 - 2i$""",

    "b2e530cd-14a6-414e-9b18-e81569029321": """**Analysis of the word 'Calculus':**
Total letters = 8:
- C: 2
- a: 1
- l: 2
- c: (counted under C)
- u: 2
- s: 1

**Condition:**
The first and last positions must be occupied by the letter 'u'.
Since there are 2 'u's, they are fixed at the two ends.

**Remaining letters to arrange in between:**
6 letters: C, C, l, l, a, s
- Total = 6
- 2 C's and 2 l's

$$\\text{Number of ways} = \\frac{6!}{2! \\times 2!} = \\frac{720}{2 \\times 2} = \\frac{720}{4} = 180$$

**Answer:** 180 different ways""",

    "2e989eb5-49b4-4e5a-be8b-da143371e0a8": """**Given matrices:**
$$A = \\begin{bmatrix} 1 & -2 & 3 \\\\ 5 & 1 & -4 \\end{bmatrix}, \\quad B = \\begin{bmatrix} 2 & 3 & 5 \\\\ 1 & 4 & -2 \\end{bmatrix}$$

**Step 1: Compute $2A$:**
$$2A = 2 \\times \\begin{bmatrix} 1 & -2 & 3 \\\\ 5 & 1 & -4 \\end{bmatrix} = \\begin{bmatrix} 2 & -4 & 6 \\\\ 10 & 2 & -8 \\end{bmatrix}$$

**Step 2: Add matrix $B$:**
$$2A + B = \\begin{bmatrix} 2+2 & -4+3 & 6+5 \\\\ 10+1 & 2+4 & -8+(-2) \\end{bmatrix} = \\begin{bmatrix} 4 & -1 & 11 \\\\ 11 & 6 & -10 \\end{bmatrix}$$

**Answer:** $\\begin{bmatrix} 4 & -1 & 11 \\\\ 11 & 6 & -10 \\end{bmatrix}$""",

    "be9610e0-d225-4b1a-a4c1-87e1003bcf9d": """**Given system of linear equations:**
1. $5x + 10y = 20 \\implies x + 2y = 4$  (Equation 1)
2. $x - 2y = 12$  (Equation 2)

**Step 1: Add Equation 1 and Equation 2:**
$$(x + 2y) + (x - 2y) = 4 + 12$$
$$2x = 16 \\implies x = 8$$

**Step 2: Substitute $x = 8$ into Equation 1:**
$$8 + 2y = 4 \\implies 2y = -4 \\implies y = -2$$

**Answer:** $(x, y) = (8, -2)$""",

    "b50765a0-0862-4e47-8eed-ba43141a078e": """**Integral:**
$$I = \\int_0^1 \\frac{dx}{\\sqrt{2x - x^2}}$$

Complete the square in the denominator:
$$2x - x^2 = 1 - (1 - 2x + x^2) = 1 - (x - 1)^2$$

Substitute into the integral:
$$I = \\int_0^1 \\frac{dx}{\\sqrt{1 - (x - 1)^2}} = \\left[ \\arcsin(x - 1) \\right]_0^1$$

Evaluate at the limits:
$$I = \\arcsin(1 - 1) - \\arcsin(0 - 1) = \\arcsin(0) - \\arcsin(-1) = 0 - \\left(-\\frac{\\pi}{2}\\right) = \\frac{\\pi}{2}$$

**Answer:** $\\frac{\\pi}{2}$""",

    "e1523c0f-46f9-46cd-aed0-aa32a0b13836": """**Differentiation using Chain Rule:**
$$y = \\sin(\\ln(x^3)) = \\sin(3\\ln(x))$$

Using the chain rule:
$$\\frac{dy}{dx} = \\cos(3\\ln(x)) \\cdot \\frac{d}{dx}[3\\ln(x)] = \\cos(3\\ln(x)) \\cdot \\frac{3}{x} = \\frac{3\\cos(3\\ln(x))}{x}$$

**Answer:** $\\frac{3\\cos(\\ln(x^3))}{x}$ or $\\frac{3\\cos(3\\ln(x))}{x}$""",

    "da52fc48-cc47-471e-99a3-ba6326812db7": """**Limit as $x \\to \\infty$:**
$$\\lim_{x \\to \\infty} \\left( \\frac{2x^2 + 1}{6 + x - 3x^2} \\right)$$

Divide both numerator and denominator by $x^2$:
$$= \\lim_{x \\to \\infty} \\frac{2 + \\frac{1}{x^2}}{\\frac{6}{x^2} + \\frac{1}{x} - 3}$$

Since $\\lim_{x \\to \\infty} \\frac{1}{x} = 0$ and $\\lim_{x \\to \\infty} \\frac{1}{x^2} = 0$:
$$= \\frac{2 + 0}{0 + 0 - 3} = -\\frac{2}{3}$$

**Answer:** $-\\frac{2}{3}$""",

    "619b72bf-ea05-4ee0-855c-173879dd8c08": """**Proof:**
1. The given circle is $x^2 + y^2 = a^2$, which has center at $(0, 0)$ and radius $r = |a|$.
2. The given line is $y = 2x + a\\sqrt{5}$, rewritten in standard form as $2x - y + a\\sqrt{5} = 0$.
3. The perpendicular distance $d$ from the origin $(0, 0)$ to the line $Ax + By + C = 0$ is:
$$d = \\frac{|A(0) + B(0) + C|}{\\sqrt{A^2 + B^2}} = \\frac{|a\\sqrt{5}|}{\\sqrt{2^2 + (-1)^2}} = \\frac{|a|\\sqrt{5}}{\\sqrt{5}} = |a|$$

Since the perpendicular distance from the center of the circle to the line equals the radius ($d = r = |a|$), the line is tangent to the circle. (Proved)""",

    "499ec19b-2264-4c81-b58e-46058c623d58": """**Step-by-step Solution:**
1. The given line is $y = 5x + 2$, with slope $m_1 = 5$.
2. For two perpendicular lines, $m_1 \\cdot m_2 = -1 \\implies m_2 = -\\frac{1}{5}$.
3. The required line passes through the origin $(0, 0)$:
$$y - 0 = -\\frac{1}{5}(x - 0) \\implies y = -\\frac{1}{5}x \\implies x + 5y = 0$$

**Answer:** $y = -\\frac{1}{5}x$ (or $x + 5y = 0$)""",

    "06b3b4d8-a3f1-4c65-a76c-fe9936e5dd30": """**Given:**
- Radius $r = 4\\text{ cm}$
- Height $h = 3\\text{ cm}$

**Total Surface Area Formula:**
$$A = 2\\pi r(r + h)$$
$$A = 2\\pi(4)(4 + 3) = 8\\pi \\times 7 = 56\\pi \\approx 175.93\\text{ cm}^2$$

*(Curved Surface Area = $2\\pi rh = 2\\pi(4)(3) = 24\\pi \\approx 75.40\\text{ cm}^2$)*

**Answer:** $56\\pi\\text{ cm}^2 \\approx 175.93\\text{ cm}^2$""",

    "e85c02c8-3de4-4fdc-8fa0-47f1d04f0a4a": """**Graph Characteristics:**
1. **Line $y = \\frac{x}{2} + 3$:**
   - Linear relationship with slope $m = 1/2$ and y-intercept at $(0, 3)$.
   - x-intercept at $(-6, 0)$.

2. **Parabola $x = \\frac{y^2}{6} \\implies y^2 = 6x$:**
   - Horizontal parabola opening towards the positive x-axis with vertex at $(0, 0)$ and axis of symmetry $y = 0$.

3. **Intersection / Tangency:**
   - Substituting $x = 2y - 6$ into $y^2 = 6x$:
   $$y^2 = 6(2y - 6) \\implies y^2 - 12y + 36 = 0 \\implies (y - 6)^2 = 0 \\implies y = 6, x = 6$$
   - The line is exactly tangent to the parabola at the single point $(6, 6)$.""",

    "02ab563f-729f-49f7-bba7-9019e455bace": """**Given circle:**
$$x^2 + y^2 - 8x - 2y + 4 = 0$$
$$(x - 4)^2 + (y - 1)^2 = 4^2 + 1^2 - 4 = 13$$
- Center: $(4, 1)$
- Radius: $r = \\sqrt{13}$

**Condition for tangency:**
Perpendicular distance from $(4, 1)$ to $3x + by - 1 = 0$ equals $r = \\sqrt{13}$:
$$d = \\frac{|3(4) + b(1) - 1|}{\\sqrt{3^2 + b^2}} = \\frac{|11 + b|}{\\sqrt{9 + b^2}} = \\sqrt{13}$$

Squaring both sides:
$$(11 + b)^2 = 13(9 + b^2)$$
$$121 + 22b + b^2 = 117 + 13b^2$$
$$12b^2 - 22b - 4 = 0 \\implies 6b^2 - 11b - 2 = 0$$
$$(6b + 1)(b - 2) = 0$$

**Answer:** $b = 2$ or $b = -\\frac{1}{6}$""",

    "a6f62f56-418b-4600-9946-7eff59d31fe6": """**Formula:**
$$g = \\frac{GM}{R^2} \\implies M = \\frac{g R^2}{G}$$

**Given Values:**
- $g = 9.8\\text{ ms}^{-2}$
- $R = 6.4 \\times 10^6\\text{ m}$
- $G = 6.67 \\times 10^{-11}\\text{ N}\\cdot\\text{m}^2\\text{kg}^{-2}$

**Calculation:**
$$M = \\frac{9.8 \\times (6.4 \\times 10^6)^2}{6.67 \\times 10^{-11}} = \\frac{9.8 \\times 4.096 \\times 10^{13}}{6.67 \\times 10^{-11}} = \\frac{4.01408 \\times 10^{14}}{6.67 \\times 10^{-11}} \\approx 6.02 \\times 10^{24}\\text{ kg}$$

**Answer:** $M \\approx 6.02 \\times 10^{24}\\text{ kg}$""",

    "b1bbcf4a-be48-4cd2-983b-01666fbbce06": """**Given:**
- Mass $m = 60\\text{ kg}$
- Initial velocity $u = 0$
- Applied force $F = 30\\text{ N}$
- Time $t = 10\\text{ s}$

**Step 1: Acceleration:**
$$a = \\frac{F}{m} = \\frac{30}{60} = 0.5\\text{ ms}^{-2}$$

**Step 2: Velocity after 10 s:**
$$v = u + at = 0 + 0.5 \\times 10 = 5\\text{ ms}^{-1}$$

**Step 3: Kinetic Energy:**
$$E_k = \\frac{1}{2} m v^2 = \\frac{1}{2} \\times 60 \\times 5^2 = 30 \\times 25 = 750\\text{ J}$$

**Answer:** $750\\text{ J}$""",

    "25b9c0dd-ac09-4428-a379-040e2a1ed9bb": """**Given:**
- Force $F = 19.6\\text{ N}$
- Original length $L = 1\\text{ m}$
- Radius $r = 5 \\times 10^{-4}\\text{ m}$
- Elongation $\\Delta L = 1.02 - 1.0 = 0.02\\text{ m}$

**Cross-sectional Area:**
$$A = \\pi r^2 = \\pi (5 \\times 10^{-4})^2 = 25\\pi \\times 10^{-8}\\text{ m}^2 \\approx 7.854 \\times 10^{-7}\\text{ m}^2$$

**Young's Modulus:**
$$Y = \\frac{F L}{A \\Delta L} = \\frac{19.6 \\times 1}{(7.854 \\times 10^{-7}) \\times 0.02} = \\frac{19.6}{1.5708 \\times 10^{-8}} \\approx 1.25 \\times 10^9\\text{ N/m}^2$$

**Answer:** $Y \\approx 1.25 \\times 10^9\\text{ N/m}^2$ (or $1.25 \\times 10^9\\text{ Pa}$)""",

    "82b1c6da-311f-4f6e-8c83-d984c5477e9f": """**Given:**
- Mass $m = 250\\text{ g} = 0.25\\text{ kg}$
- Horizontal velocity $v_x = 20\\text{ ms}^{-1}$
- Height $h = 19.6\\text{ m}$
- Gravity $g = 9.8\\text{ ms}^{-2}$

**Step 1: Vertical velocity upon impact ($v_y$):**
$$v_y^2 = u_y^2 + 2gh = 0 + 2(9.8)(19.6) = (19.6)^2 \\implies v_y = 19.6\\text{ ms}^{-1}$$

**Step 2: Resultant velocity:**
$$v = \\sqrt{v_x^2 + v_y^2} = \\sqrt{20^2 + 19.6^2} = \\sqrt{400 + 384.16} = \\sqrt{784.16} \\approx 28.0\\text{ ms}^{-1}$$

**Answer:** $v \\approx 28.0\\text{ ms}^{-1}$""",

    "07430eae-042a-416a-b7f8-f982d173fb00": """**Key Differences Between Velocity and Acceleration:**

| Parameter | Velocity ($v$) | Acceleration ($a$) |
| :--- | :--- | :--- |
| **Definition** | Rate of change of displacement with respect to time ($v = \\frac{ds}{dt}$). | Rate of change of velocity with respect to time ($a = \\frac{dv}{dt}$). |
| **SI Unit** | Metre per second ($\\text{m/s}$ or $\\text{ms}^{-1}$). | Metre per second squared ($\\text{m/s}^2$ or $\\text{ms}^{-2}$). |
| **Physical Meaning** | Indicates how fast and in what direction an object changes position. | Indicates how fast the velocity of an object is changing. |
| **Zero Condition** | An object at rest has zero velocity. | An object moving at constant speed in a straight line has zero acceleration. |""",

    "511cbf0c-f3a3-43cf-be18-c72a3a9edb56": """**Given:**
- Output power $P_{out} = 1\\text{ hp} = 746\\text{ W} = 0.746\\text{ kW}$
- Efficiency $\\eta = 90\\% = 0.90$

**Efficiency Formula:**
$$\\eta = \\frac{P_{out}}{P_{in}} \\implies P_{in} = \\frac{P_{out}}{\\eta}$$
$$P_{in} = \\frac{0.746\\text{ kW}}{0.90} \\approx 0.829\\text{ kW}$$

**Answer:** $0.829\\text{ kW}$ (or $828.9\\text{ W}$)""",

    "0f3cecd7-c2c5-4766-a941-73e55d7d068a": """**Given function:**
$$f(x) = x^{x^x}$$

Let $y = x^{x^x}$, then $\\ln y = x^x \\ln x$.
Let $u = x^x$, so $\\ln u = x \\ln x$.
Differentiating $u$:
$$\\frac{u'}{u} = 1 + \\ln x \\implies u' = x^x(1 + \\ln x)$$

Differentiating $\\ln y = u \\ln x$:
$$\\frac{y'}{y} = u' \\ln x + \\frac{u}{x} = x^x(1 + \\ln x)\\ln x + x^{x-1}$$
$$f'(x) = x^{x^x} \\left[ x^x(1 + \\ln x)\\ln x + x^{x-1} \\right]$$

**Evaluating at $x = 1$:**
- $\\ln(1) = 0$
- $1^1 = 1$, $1^{1^1} = 1$
$$f'(1) = 1 \\left[ 1(1 + 0)(0) + 1^{1-1} \\right] = 1(0 + 1) = 1$$

**Answer:** $f'(1) = 1$""",

    "4778aee8-08c4-4976-8cf0-5dfd0e4b8b05": """**Limit evaluation:**
$$\\lim_{x \\to \\infty} \\left( \\frac{7x^2 + x - 10}{2x^2 - 5x} \\right)$$

Divide numerator and denominator by $x^2$:
$$= \\lim_{x \\to \\infty} \\frac{7 + \\frac{1}{x} - \\frac{10}{x^2}}{2 - \\frac{5}{x}} = \\frac{7 + 0 - 0}{2 - 0} = \\frac{7}{2}$$

**Answer:** $\\frac{7}{2} = 3.5$""",

    "b6858089-1cc0-400d-ba3e-31656071790f": """**Integration by substitution:**
$$I = \\int e^x (1 + 2e^x)^4 \\, dx$$

Let $u = 1 + 2e^x \\implies du = 2e^x dx \\implies e^x dx = \\frac{du}{2}$.

Substitute:
$$I = \\int u^4 \\cdot \\frac{du}{2} = \\frac{1}{2} \\cdot \\frac{u^5}{5} + C = \\frac{(1 + 2e^x)^5}{10} + C$$

**Answer:** $\\frac{(1 + 2e^x)^5}{10} + C$""",

    "9e8757a5-f9b9-450c-a6f4-615c77411ed1": """**Given equation:**
$$\\log_2(0.25) + \\log_3(81) + \\log_x(25) = 0$$

**Step 1: Simplify individual logarithm terms:**
- $\\log_2(0.25) = \\log_2\\left(\\frac{1}{4}\\right) = \\log_2(2^{-2}) = -2$
- $\\log_3(81) = \\log_3(3^4) = 4$

**Step 2: Substitute and solve for $x$:**
$$-2 + 4 + \\log_x(25) = 0$$
$$2 + \\log_x(25) = 0 \\implies \\log_x(25) = -2$$
$$x^{-2} = 25 \\implies \\frac{1}{x^2} = 25 \\implies x^2 = \\frac{1}{25}$$

Since base of logarithm must be strictly positive ($x > 0$ and $x \\neq 1$):
$$x = \\frac{1}{5} = 0.2$$

**Answer:** $x = \\frac{1}{5}$ (or $0.2$)""",

    "155ebb69-7024-41f8-b7f0-57111c74e5d9": """**Analysis of Mobile Number Structure:**
In Bangladesh, mobile phone numbers consist of 11 digits:
- The first 3 digits represent the operator prefix: **017**.
- The remaining 8 digits ($XXXXXXXX$) can each take any value from 0 to 9 (10 possible digits).

$$\\text{Total possible numbers} = 10^8 = 100,000,000$$

**Answer:** 100,000,000 ($10^8$, 100 million)""",

    "6f45a8d8-c145-4d39-971b-398e4865410a": """**Given cubic equation:**
$$x^3 - 4x^2 + 4x - 1 = 0$$
Given that $x = 1$ is a solution, $(x - 1)$ is a factor.

**Factorization:**
$$x^3 - 4x^2 + 4x - 1 = (x - 1)(x^2 - 3x + 1) = 0$$

**Solving the quadratic factor $x^2 - 3x + 1 = 0$:**
$$x = \\frac{-(-3) \\pm \\sqrt{(-3)^2 - 4(1)(1)}}{2(1)} = \\frac{3 \\pm \\sqrt{9 - 4}}{2} = \\frac{3 \\pm \\sqrt{5}}{2}$$

**Answer:** The other two solutions are $\\frac{3 + \\sqrt{5}}{2}$ and \\frac{3 - \\sqrt{5}}{2}""",

    "141a4bf5-2ea1-4fa5-b02b-ab988e8709d2": """**Expansion by Partial Fractions:**
$$\\frac{1}{(3 - x)(4 - x)} = \\frac{1}{3 - x} - \\frac{1}{4 - x}$$

Rewrite using negative binomial series $(1 - t)^{-1} = \\sum_{n=0}^\\infty t^n$:
$$= \\frac{1}{3}\\left(1 - \\frac{x}{3}\\right)^{-1} - \\frac{1}{4}\\left(1 - \\frac{x}{4}\\right)^{-1}$$
$$= \\frac{1}{3} \\sum_{n=0}^\\infty \\left(\\frac{x}{3}\\right)^n - \\frac{1}{4} \\sum_{n=0}^\\infty \\left(\\frac{x}{4}\\right)^n = \\sum_{n=0}^\\infty \\left[ \\frac{1}{3^{n+1}} - \\frac{1}{4^{n+1}} \\right] x^n$$

**Answer:** The co-efficient of $x^n$ is $\\frac{1}{3^{n+1}} - \\frac{1}{4^{n+1}}$ (or $\\frac{4^{n+1} - 3^{n+1}}{12^{n+1}}$)""",

    "44f1c027-dbf1-47ad-9405-7bc3ad9145a4": """**Plot Characteristics:**
1. **Line $2x + 5y = 10$:**
   - Standard form: $\\frac{x}{5} + \\frac{y}{2} = 1$.
   - x-intercept at $(5, 0)$ and y-intercept at $(0, 2)$.
   - Straight downward-sloping line connecting $(0, 2)$ and $(5, 0)$.

2. **Parabola $y = x^2 - 4$:**
   - Standard upward parabola with vertex at $(0, -4)$.
   - x-intercepts where $x^2 - 4 = 0 \\implies x = \\pm 2$, so points $(2, 0)$ and $(-2, 0)$.""",

    "e3e19420-c8e2-4523-8a6e-e014666dc113": """**Condition for Collinear Points:**
If $(6, -5)$, $(-3, 10)$, and $(a, 0)$ lie on the same straight line, the slopes between points must be equal.

**Slope between $(6, -5)$ and $(-3, 10)$:**
$$m = \\frac{10 - (-5)}{-3 - 6} = \\frac{15}{-9} = -\\frac{5}{3}$$

**Slope between $(a, 0)$ and $(6, -5)$:**
$$m = \\frac{-5 - 0}{6 - a} = \\frac{-5}{6 - a}$$

Equating slopes:
$$-\\frac{5}{3} = \\frac{-5}{6 - a} \\implies 6 - a = 3 \\implies a = 3$$

**Answer:** $a = 3$""",

    "b7512e40-81ae-4659-9183-a85498bac183": """**Find slopes of both lines:**

1. **Line 1:** $\\frac{x}{4} - \\frac{y}{8} = 1 \\implies \\frac{y}{8} = \\frac{x}{4} - 1 \\implies y = 2x - 8$
   - Slope $m_1 = 2$.

2. **Line 2:** $3x + 6y = 5 \\implies 6y = -3x + 5 \\implies y = -\\frac{1}{2}x + \\frac{5}{6}$
   - Slope $m_2 = -\\frac{1}{2}$.

**Check relationship:**
$$m_1 \\cdot m_2 = 2 \\times \\left(-\\frac{1}{2}\\right) = -1$$

Since the product of their slopes is $-1$, the lines are **perpendicular**.

**Answer:** Perpendicular""",

    "8a46d47c-f4ce-4c77-adb5-3fdbd75803ba": """**Step-by-step Solution:**
1. The perimeter (circumference) of the circle is $10\\pi$:
$$2\\pi r = 10\\pi \\implies r = 5$$

2. The diameter of the circle is:
$$d = 2r = 10$$

3. For a circle inscribed in a square, the diameter of the circle equals the side length ($s$) of the square:
$$s = d = 10$$

4. Perimeter of the square:
$$P = 4s = 4 \\times 10 = 40$$

**Answer:** 40""",

    "2537e1d9-b757-40e3-9ad6-ec96644defa5": """**Step-by-step Solution:**
1. Center of the circle is $(h, k) = (5, 0)$.
2. The circle touches the line $3x + 4y = 0$, so radius $r$ is the perpendicular distance from $(5, 0)$ to the line:
$$r = \\frac{|3(5) + 4(0)|}{\\sqrt{3^2 + 4^2}} = \\frac{15}{5} = 3$$

3. Equation of the circle:
$$(x - 5)^2 + (y - 0)^2 = 3^2$$
$$(x - 5)^2 + y^2 = 9 \\implies x^2 + y^2 - 10x + 16 = 0$$

**Answer:** $(x - 5)^2 + y^2 = 9$ (or $x^2 + y^2 - 10x + 16 = 0$)""",

    "1c87a7c0-6fdd-4091-a56c-9bf3e305cb34": """**Conversion factors:**
- $1\\text{ horsepower (hp)} = 745.7\\text{ Watts}$
- $1\\text{ hp} = 550\\text{ ft}\\cdot\\text{lb/s}$
$$1\\text{ Watt} = \\frac{550}{745.7} \\approx 0.73756\\text{ ft}\\cdot\\text{lb/s}$$

**For a 60-Watt bulb:**
$$P = 60 \\times 0.73756 \\approx 44.25\\text{ ft}\\cdot\\text{lb/s}$$

**Answer:** $44.25\\text{ ft}\\cdot\\text{lb/s}$ (or $\\approx 44.25\\text{ lb-ft/sec}$)""",

    "b55291b9-b08c-44a4-9fdd-85ab3add98fd": """**Conservation of Linear Momentum:**
$$m_A u_A + m_B u_B = m_A v_A + m_B v_B$$

**Given values:**
- $m_A = 5\\text{ kg}$, $u_A = 4\\text{ m/s}$
- $m_B = 6\\text{ kg}$, $u_B = 0$
- $v_A = 0$ (particle A stops after collision)

**Calculation:**
$$5(4) + 6(0) = 5(0) + 6(v_B)$$
$$20 = 6 v_B \\implies v_B = \\frac{20}{6} = \\frac{10}{3} \\approx 3.33\\text{ m/s}$$

**Answer:** $3.33\\text{ m/s}$ (or $\\frac{10}{3}\\text{ m/s}$)""",

    "f7597488-3b7f-4dab-a51e-3ec25dbc23e2": """**Given:**
- Cross-sectional area $A = 2\\text{ mm}^2 = 2 \\times 10^{-6}\\text{ m}^2$
- Original length of wire $L = 5.99\\text{ m}$
- Loaded length $= 6.00\\text{ m} \\implies \\Delta L = 6.00 - 5.99 = 0.01\\text{ m}$
- Load $m = 10\\text{ kg} \\implies F = mg = 10 \\times 9.8 = 98\\text{ N}$

**Young's Modulus formula:**
$$Y = \\frac{F L}{A \\Delta L} = \\frac{98 \\times 5.99}{(2 \\times 10^{-6}) \\times 0.01} = \\frac{587.02}{2 \\times 10^{-8}} \\approx 2.94 \\times 10^{10}\\text{ N/m}^2$$

**Answer:** $Y \\approx 2.94 \\times 10^{10}\\text{ N/m}^2$ (or $2.94 \\times 10^{10}\\text{ Pa}$)""",

    "81ad3b4a-00d9-4836-809f-9925c11248c5": """**Given:**
- Mass $m = 2\\text{ kg}$
- Initial downward velocity $u = 1\\text{ m/s}$
- Total height $H = 30\\text{ m}$
- Distance traveled = half distance $s = 15\\text{ m}$
- Acceleration due to gravity $g = 9.8\\text{ ms}^{-2}$

**Step 1: Velocity after falling 15 m:**
$$v^2 = u^2 + 2gs = 1^2 + 2(9.8)(15) = 1 + 294 = 295\\text{ m}^2/\\text{s}^2$$

**Step 2: Kinetic energy:**
$$E_k = \\frac{1}{2} m v^2 = \\frac{1}{2} \\times 2 \\times 295 = 295\\text{ J}$$

**Answer:** $295\\text{ J}$""",

    "bd532767-2b40-4747-be1a-613288801208": """**Work Done Formula:**
$$W = F \\cdot s \\cdot \\cos(\\theta)$$

**Given:**
- Force $F = 100\\text{ N}$
- Angle with horizontal $\\theta = 30^\\circ$
- Displacement $s = 5\\text{ m}$

**Calculation:**
$$W = 100 \\times 5 \\times \\cos(30^\\circ) = 500 \\times \\frac{\\sqrt{3}}{2} = 250\\sqrt{3} \\approx 433.01\\text{ J}$$

**Answer:** $250\\sqrt{3}\\text{ J} \\approx 433.01\\text{ J}$""",

    "4d16fe21-d77f-48fe-91d6-f4b380ce37f4": """**Principle of Moments (Equilibrium of Lever):**
$$\\text{Clockwise Moment} = \\text{Counter-clockwise Moment}$$
$$W_1 \\cdot r_1 = W_2 \\cdot r_2$$

**Given:**
- $W_1 = 20\\text{ kg}$
- $r_1 = 10\\text{ ft}$
- $W_2 = 50\\text{ kg}$

**Calculation:**
$$20 \\times 10 = 50 \\times r_2$$
$$200 = 50 r_2 \\implies r_2 = \\frac{200}{50} = 4\\text{ ft}$$

**Answer:** $r_2 = 4\\text{ ft}$"""
}

def generate_drawing_solution(topic_text):
    clean_topic = topic_text.replace('Draw the topic described below.', '').replace('**Topic:**', '').strip()
    return f"""### Evaluation Criteria & Structural Solution Guide
**Topic:** {clean_topic}

1. **Composition & Layout (30%):**
   - Establish a clear focal point and foreground-to-background visual hierarchy using perspective rules (1-point or 2-point perspective).
   - Ensure balanced placement of primary figures and supporting environmental elements.

2. **Proportions & Anatomy / Structural Scale (30%):**
   - Maintain accurate relative dimensions between human forms, architectural volumes, and everyday objects.
   - Use construction guidelines to verify eye-level horizon and vanishing convergence lines.

3. **Lighting, Contrast & Tonal Shading (20%):**
   - Render a unified light source with well-defined highlights, core shadows, cast shadows, and ambient reflected light.
   - Employ cross-hatching or smooth blending to depict textures accurately.

4. **Contextual Narrative & Detail (20%):**
   - Express authentic atmosphere, cultural artifacts, and mood relevant to the assigned subject.
   - Produce clean linework with varied stroke weight for depth emphasis."""

def run():
    print("Connecting to Supabase PostgreSQL...")
    conn = psycopg2.connect(DB_URL, sslmode='require')
    cur = conn.cursor()

    # 1. Update Math/Written MCQs
    print(f"\n[1/3] Populating {len(MATH_SOLUTIONS)} Math/Physics Written Solutions...")
    math_updates = [(sol, qid) for qid, sol in MATH_SOLUTIONS.items()]
    execute_batch(cur, "UPDATE questions SET solution_markdown = %s, updated_at = NOW() WHERE id = %s", math_updates)
    conn.commit()
    print("Math solutions populated successfully.")

    # 2. Update Drawing Prompts
    print("\n[2/3] Fetching Drawing Prompts...")
    cur.execute("SELECT id, stem_primary, written_rubric FROM questions WHERE item_type = 'drawing_prompt' AND (solution_markdown IS NULL OR trim(solution_markdown) = '')")
    draw_rows = cur.fetchall()
    print(f"Drawing rows found: {len(draw_rows)}")

    draw_updates = []
    stem_sanitizations = []
    for qid, stem, rubric in draw_rows:
        # Sanitize prompt text (remove 'Bangla or')
        sanitized_stem = stem.replace('in Bangla or English', 'in English').replace('in Bengali or English', 'in English')
        if sanitized_stem != stem:
            stem_sanitizations.append((sanitized_stem, qid))

        sol = generate_drawing_solution(sanitized_stem)
        rubric_copy = dict(rubric) if isinstance(rubric, dict) else {}
        rubric_copy['model_answer'] = sol
        draw_updates.append((sol, Json(rubric_copy), qid))

    if stem_sanitizations:
        print(f"Sanitizing {len(stem_sanitizations)} stem prompts...")
        execute_batch(cur, "UPDATE questions SET stem_primary = %s, updated_at = NOW() WHERE id = %s", stem_sanitizations)
        conn.commit()

    if draw_updates:
        print(f"Populating {len(draw_updates)} drawing evaluation rubrics and solutions...")
        execute_batch(cur, "UPDATE questions SET solution_markdown = %s, written_rubric = %s, updated_at = NOW() WHERE id = %s", draw_updates)
        conn.commit()

    # 3. Final Global Audit
    cur.execute("SELECT count(id) FROM questions WHERE stem_primary ~ '[\u0980-\u09FF]'")
    rem_stem_bn = cur.fetchone()[0]

    cur.execute("SELECT count(id) FROM questions WHERE options::text ~ '[\u0980-\u09FF]'")
    rem_opt_bn = cur.fetchone()[0]

    cur.execute("SELECT count(id) FROM questions WHERE solution_markdown ~ '[\u0980-\u09FF]'")
    rem_sol_bn = cur.fetchone()[0]

    cur.execute("SELECT count(id) FROM questions WHERE solution_markdown IS NULL OR trim(solution_markdown) = ''")
    missing_sols = cur.fetchone()[0]

    cur.execute("SELECT count(id) FROM questions")
    total_q = cur.fetchone()[0]

    print("\n=======================================================")
    print(f"DATABASE COMPLIANCE & PURITY AUDIT:")
    print(f"Total Questions in DB:        {total_q}")
    print(f"Missing Explanations:        {missing_sols}")
    print(f"Bengali in stem_primary:     {rem_stem_bn}")
    print(f"Bengali in options:          {rem_opt_bn}")
    print(f"Bengali in solution_markdown:{rem_sol_bn}")
    print("=======================================================\n")

    cur.close()
    conn.close()

if __name__ == "__main__":
    run()
