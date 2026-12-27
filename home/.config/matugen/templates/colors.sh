#!/bin/sh
<* for name, value in colors *>
export {{name}}={{value.default.hex}}
<* endfor *>

export primary_stripped={{colors.primary.default.hex_stripped}}