/// Pure-Dart recursive-descent LaTeX math AST parser and nested-brace-safe Unicode formatter.
library;

/// Base node for the parsed offline LaTeX math abstract syntax tree.
sealed class StudioMathNode {
  const StudioMathNode();
}

/// Horizontal sequence of math nodes.
class StudioMathRow extends StudioMathNode {
  const StudioMathRow(this.children);

  final List<StudioMathNode> children;
}

/// Leaf text token (variable, number, operator, function name, or symbol).
class StudioMathText extends StudioMathNode {
  const StudioMathText(
    this.text, {
    this.italic = false,
    this.bold = false,
    this.isOperator = false,
    this.isBigOp = false,
  });

  final String text;
  final bool italic;
  final bool bold;
  final bool isOperator;
  final bool isBigOp;
}

/// Vertical fraction (`\frac{num}{den}`) or stacked binomial (`showBar: false`).
class StudioMathFrac extends StudioMathNode {
  const StudioMathFrac(this.numerator, this.denominator, {this.showBar = true});

  final StudioMathNode numerator;
  final StudioMathNode denominator;
  final bool showBar;
}

/// Square root or nth root (`\sqrt[index]{radicand}`).
class StudioMathSqrt extends StudioMathNode {
  const StudioMathSqrt(this.radicand, {this.index});

  final StudioMathNode radicand;
  final StudioMathNode? index;
}

/// Base expression decorated with superscript and/or subscript.
class StudioMathScripts extends StudioMathNode {
  const StudioMathScripts(this.base, {this.sup, this.sub});

  final StudioMathNode base;
  final StudioMathNode? sup;
  final StudioMathNode? sub;
}

/// Expression enclosed by stretchy left/right delimiters (`\left...\right`).
class StudioMathDelimiter extends StudioMathNode {
  const StudioMathDelimiter(this.left, this.right, this.body);

  final String left;
  final String right;
  final StudioMathNode body;
}

/// Over/under accent decoration (`overline`, `underline`, `hat`, `vec`, `tilde`, `dot`, `ddot`).
class StudioMathAccent extends StudioMathNode {
  const StudioMathAccent(this.kind, this.body);

  final String kind;
  final StudioMathNode body;
}

/// Multi-row matrix, cases block, aligned equations, or top-level `\\` line breaks.
class StudioMathMatrix extends StudioMathNode {
  const StudioMathMatrix(
    this.rows, {
    this.left = '',
    this.right = '',
    this.alignPairs = false,
  });

  final List<List<StudioMathNode>> rows;
  final String left;
  final String right;
  final bool alignPairs;
}

/// Explicit horizontal spacing in `em` units.
class StudioMathSpace extends StudioMathNode {
  const StudioMathSpace(this.em);

  final double em;
}

const Map<String, String> _kLatexSymbols = {
  // Lowercase Greek
  'alpha': 'α', 'beta': 'β', 'gamma': 'γ', 'delta': 'δ', 'epsilon': 'ε',
  'varepsilon': 'ε', 'zeta': 'ζ', 'eta': 'η', 'theta': 'θ', 'vartheta': 'ϑ',
  'iota': 'ι', 'kappa': 'κ', 'lambda': 'λ', 'mu': 'μ', 'nu': 'ν', 'xi': 'ξ',
  'omicron': 'ο', 'pi': 'π', 'varpi': 'ϖ', 'rho': 'ρ', 'varrho': 'ϱ',
  'sigma': 'σ', 'varsigma': 'ς', 'tau': 'τ', 'upsilon': 'υ', 'phi': 'φ',
  'varphi': 'ϕ', 'chi': 'χ', 'psi': 'ψ', 'omega': 'ω',
  // Uppercase Greek
  'Gamma': 'Γ', 'Delta': 'Δ', 'Theta': 'Θ', 'Lambda': 'Λ', 'Xi': 'Ξ',
  'Pi': 'Π', 'Sigma': 'Σ', 'Upsilon': 'Υ', 'Phi': 'Φ', 'Psi': 'Ψ', 'Omega': 'Ω',
  // Binary / arithmetic / relation operators
  'times': '×', 'div': '÷', 'pm': '±', 'mp': '∓', 'cdot': '·', 'bullet': '•',
  'ast': '∗', 'star': '⋆', 'circ': '∘', 'oplus': '⊕', 'otimes': '⊗',
  'ominus': '⊖', 'oslash': '⊘', 'odot': '⊙',
  'leq': '≤', 'le': '≤', 'geq': '≥', 'ge': '≥', 'neq': '≠', 'ne': '≠',
  'approx': '≈', 'equiv': '≡', 'sim': '∼', 'simeq': '≃', 'cong': '≅',
  'propto': '∝', 'll': '≪', 'gg': '≫', 'doteq': '≐', 'asymp': '≍',
  'perp': '⊥', 'parallel': '∥', 'mid': '∣', 'nmid': '∤',
  // Set / logic
  'notin': '∉', 'in': '∈', 'ni': '∋', 'subseteq': '⊆', 'subset': '⊂',
  'supseteq': '⊇', 'supset': '⊃', 'subsetneq': '⊊', 'supsetneq': '⊋',
  'cup': '∪', 'cap': '∩', 'setminus': '∖', 'emptyset': '∅', 'varnothing': '∅',
  'forall': '∀', 'exists': '∃', 'nexists': '∄', 'neg': '¬', 'lnot': '¬',
  'land': '∧', 'wedge': '∧', 'lor': '∨', 'vee': '∨', 'implies': '⇒',
  'iff': '⇔', 'therefore': '∴', 'because': '∵',
  // Arrows
  'rightarrow': '→', 'to': '→', 'leftarrow': '←', 'gets': '←',
  'leftrightarrow': '↔', 'Rightarrow': '⇒', 'Leftarrow': '⇐',
  'Leftrightarrow': '⇔', 'mapsto': '↦', 'longrightarrow': '⟶',
  'longleftarrow': '⟵', 'longleftrightarrow': '⟷',
  'Longrightarrow': '⟹', 'Longleftarrow': '⟸', 'Longleftrightarrow': '⟺',
  'uparrow': '↑', 'downarrow': '↓', 'updownarrow': '↕',
  'Uparrow': '⇑', 'Downarrow': '⇓', 'nearrow': '↗', 'searrow': '↘',
  // Misc symbols
  'infty': '∞', 'partial': '∂', 'nabla': '∇', 'degree': '°', 'prime': '′',
  'hbar': 'ℏ', 'ell': 'ℓ', 'Re': 'ℜ', 'Im': 'ℑ', 'aleph': 'ℵ',
  'wp': '℘', 'angle': '∠', 'triangle': '△', 'square': '□',
  'cdots': '⋯', 'ldots': '…', 'dots': '…', 'vdots': '⋮', 'ddots': '⋱',
  'colon': ':', 'vert': '|', 'Vert': '‖',
};

const Set<String> _kBinaryOperatorSymbols = {
  'times', 'div', 'pm', 'mp', 'cdot', 'bullet', 'ast', 'star', 'circ',
  'oplus', 'otimes', 'ominus', 'oslash', 'odot',
  'leq', 'le', 'geq', 'ge', 'neq', 'ne', 'approx', 'equiv', 'sim', 'simeq',
  'cong', 'propto', 'll', 'gg', 'doteq', 'asymp', 'perp', 'parallel',
  'mid', 'nmid', 'notin', 'in', 'ni', 'subseteq', 'subset', 'supseteq',
  'supset', 'subsetneq', 'supsetneq', 'cup', 'cap', 'setminus', 'land',
  'wedge', 'lor', 'vee', 'implies', 'iff', 'rightarrow', 'to', 'leftarrow',
  'gets', 'leftrightarrow', 'Rightarrow', 'Leftarrow', 'Leftrightarrow',
  'mapsto', 'longrightarrow', 'longleftarrow', 'longleftrightarrow',
  'Longrightarrow', 'Longleftarrow', 'Longleftrightarrow',
};

const Map<String, String> _kBigOperators = {
  'sum': '∑', 'prod': '∏', 'coprod': '∐',
  'int': '∫', 'iint': '∬', 'iiint': '∭', 'oint': '∮',
  'bigcup': '⋃', 'bigcap': '⋂', 'bigoplus': '⨁', 'bigotimes': '⨂',
  'lim': 'lim', 'limsup': 'lim sup', 'liminf': 'lim inf',
  'max': 'max', 'min': 'min', 'sup': 'sup', 'inf': 'inf',
};

const Set<String> _kUprightFunctions = {
  'sin', 'cos', 'tan', 'cot', 'sec', 'csc',
  'arcsin', 'arccos', 'arctan', 'sinh', 'cosh', 'tanh',
  'log', 'ln', 'lg', 'exp', 'det', 'gcd', 'deg', 'dim', 'arg', 'ker',
  'mod', 'bmod', 'pmod', 'Pr', 'tr', 'rank', 'sgn', 'Re', 'Im',
};

const Map<String, String> _kBlackboardBold = {
  'R': 'ℝ', 'N': 'ℕ', 'Z': 'ℤ', 'Q': 'ℚ', 'C': 'ℂ', 'P': 'ℙ', 'E': '𝔼',
  'F': '𝔽', 'H': 'ℍ', 'K': '𝕂',
};

const Set<String> _kSizingNoOps = {
  'displaystyle', 'textstyle', 'scriptstyle', 'scriptscriptstyle',
  'limits', 'nolimits', 'big', 'Big', 'bigg', 'Bigg',
  'bigl', 'bigr', 'Bigl', 'Bigr', 'biggl', 'biggr', 'Biggl', 'Biggr',
  'bigm', 'Bigm', 'biggm', 'Biggm', 'relax', 'strut',
};

const Map<String, String> _kAccentCommands = {
  'overline': 'overline', 'bar': 'overline', 'underline': 'underline',
  'hat': 'hat', 'widehat': 'hat', 'vec': 'vec', 'overrightarrow': 'vec',
  'tilde': 'tilde', 'widetilde': 'tilde', 'dot': 'dot', 'ddot': 'ddot',
};

const Set<String> _kTextStyleCommands = {
  'text', 'textrm', 'textup', 'mathrm', 'mathbf', 'textbf', 'boldsymbol', 'bm',
  'mathit', 'textit', 'mathbb', 'mathcal', 'mathscr', 'mathfrak', 'operatorname',
  'mbox', 'mathsf', 'mathtt',
};

const Map<String, String> _kSuperscripts = {
  '0': '⁰', '1': '¹', '2': '²', '3': '³', '4': '⁴',
  '5': '⁵', '6': '⁶', '7': '⁷', '8': '⁸', '9': '⁹',
  '+': '⁺', '-': '⁻', '=': '⁼', '(': '⁽', ')': '⁾', 'n': 'ⁿ', 'i': 'ⁱ',
};

const Map<String, String> _kSubscripts = {
  '0': '₀', '1': '₁', '2': '₂', '3': '₃', '4': '₄',
  '5': '₅', '6': '₆', '7': '₇', '8': '₈', '9': '₉',
  '+': '₊', '-': '₋', '=': '₌', '(': '₍', ')': '₎',
  'a': 'ₐ', 'e': 'ₑ', 'o': 'ₒ', 'x': 'ₓ', 'i': 'ᵢ', 'j': 'ⱼ', 'n': 'ₙ',
};

/// Parses a LaTeX math expression into a structured [StudioMathNode] AST.
StudioMathNode parseStudioLatexMath(String latex) {
  final trimmed = latex.trim();
  if (trimmed.isEmpty) return const StudioMathRow([]);
  return _LatexParser(trimmed).parseTopLevel();
}

class _LatexParser {
  _LatexParser(this.input);

  final String input;
  int pos = 0;

  bool get _atEnd => pos >= input.length;

  void _skipWhitespace() {
    while (!_atEnd) {
      final ch = input.codeUnitAt(pos);
      if (ch == 32 || ch == 9 || ch == 10 || ch == 13) {
        pos += 1;
      } else {
        break;
      }
    }
  }

  StudioMathNode parseTopLevel() {
    final rows = _parseGrid(stopAtEndEnv: false);
    if (rows.length == 1 && rows[0].length == 1) return rows[0][0];
    return StudioMathMatrix(rows);
  }

  List<List<StudioMathNode>> _parseGrid({
    required bool stopAtEndEnv,
    String? envName,
  }) {
    final rows = <List<StudioMathNode>>[];
    var currentRow = <StudioMathNode>[];
    var currentCell = <StudioMathNode>[];

    void finishCell() {
      currentRow.add(_collapseNodes(currentCell));
      currentCell = <StudioMathNode>[];
    }

    void finishRow() {
      finishCell();
      rows.add(currentRow);
      currentRow = <StudioMathNode>[];
    }

    while (!_atEnd) {
      _skipWhitespace();
      if (_atEnd) break;
      if (stopAtEndEnv && _peekCommand() == 'end') {
        final save = pos;
        _readCommand();
        final ended = _readRawBraceArg();
        if (ended == envName || envName == null) break;
        pos = save;
      }
      if (input.startsWith(r'\\', pos)) {
        pos += 2;
        if (pos < input.length && input[pos] == '*') pos += 1;
        _skipOptionalBracketArg();
        finishRow();
        continue;
      }
      if (input[pos] == '&') {
        pos += 1;
        finishCell();
        continue;
      }
      final node = _parseAtomWithScripts(currentCell);
      if (node != null) currentCell.add(node);
    }

    if (currentCell.isNotEmpty || currentRow.isNotEmpty || rows.isEmpty) {
      finishRow();
    }
    // Drop a trailing completely blank row introduced by a final `\\`.
    if (rows.length > 1 && rows.last.length == 1 && _isEmptyNode(rows.last.first)) {
      rows.removeLast();
    }
    return rows;
  }

  StudioMathNode _parseSequence({bool stopAtBrace = false, bool stopAtRight = false}) {
    final nodes = <StudioMathNode>[];
    while (!_atEnd) {
      _skipWhitespace();
      if (_atEnd) break;
      final ch = input[pos];
      if (stopAtBrace && ch == '}') {
        pos += 1;
        break;
      }
      if (stopAtRight && _peekCommand() == 'right') {
        break;
      }
      if (ch == '}' && !stopAtBrace) {
        pos += 1;
        continue;
      }
      if (input.startsWith(r'\\', pos) || ch == '&') break;
      final node = _parseAtomWithScripts(nodes);
      if (node != null) nodes.add(node);
    }
    return _collapseNodes(nodes);
  }

  StudioMathNode? _parseAtomWithScripts(List<StudioMathNode> preceding) {
    _skipWhitespace();
    if (_atEnd) return null;
    final base = _parseAtom(preceding);
    if (base == null) return null;

    StudioMathNode? sup;
    StudioMathNode? sub;
    while (true) {
      _skipWhitespace();
      if (_atEnd) break;
      final nextCmd = _peekCommand();
      if (nextCmd == 'limits' || nextCmd == 'nolimits') {
        _readCommand();
        continue;
      }
      final ch = input[pos];
      if (ch == '^') {
        pos += 1;
        final arg = _parseScriptArg();
        sup = sup == null ? arg : StudioMathRow([sup, arg]);
      } else if (ch == '_') {
        pos += 1;
        final arg = _parseScriptArg();
        sub = sub == null ? arg : StudioMathRow([sub, arg]);
      } else if (ch == "'") {
        pos += 1;
        const prime = StudioMathText('′');
        sup = sup == null ? prime : StudioMathRow([sup, prime]);
      } else {
        break;
      }
    }
    if (sup == null && sub == null) return base;
    return StudioMathScripts(base, sup: sup, sub: sub);
  }

  StudioMathNode _parseScriptArg() {
    _skipWhitespace();
    if (_atEnd) return const StudioMathRow([]);
    if (input[pos] == '{') {
      pos += 1;
      return _parseSequence(stopAtBrace: true);
    }
    return _parseAtom(const []) ?? const StudioMathRow([]);
  }

  StudioMathNode _parseRequiredArg() {
    _skipWhitespace();
    if (_atEnd) return const StudioMathRow([]);
    if (input[pos] == '{') {
      pos += 1;
      return _parseSequence(stopAtBrace: true);
    }
    return _parseAtom(const []) ?? const StudioMathRow([]);
  }

  String _readRawBraceArg() {
    _skipWhitespace();
    if (_atEnd) return '';
    if (input[pos] != '{') {
      final ch = input[pos];
      pos += 1;
      return ch;
    }
    pos += 1;
    final buf = StringBuffer();
    var depth = 1;
    while (!_atEnd && depth > 0) {
      final ch = input[pos];
      pos += 1;
      if (ch == '{') {
        depth += 1;
        buf.write(ch);
      } else if (ch == '}') {
        depth -= 1;
        if (depth > 0) buf.write(ch);
      } else if (ch == '\\' && !_atEnd) {
        buf.write(ch);
        buf.write(input[pos]);
        pos += 1;
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  String? _readOptionalBracketArg() {
    _skipWhitespace();
    if (_atEnd || input[pos] != '[') return null;
    pos += 1;
    final buf = StringBuffer();
    var depth = 1;
    while (!_atEnd && depth > 0) {
      final ch = input[pos];
      pos += 1;
      if (ch == '[') {
        depth += 1;
        buf.write(ch);
      } else if (ch == ']') {
        depth -= 1;
        if (depth > 0) buf.write(ch);
      } else {
        buf.write(ch);
      }
    }
    return buf.toString();
  }

  void _skipOptionalBracketArg() => _readOptionalBracketArg();

  String? _peekCommand() {
    if (_atEnd || input[pos] != '\\') return null;
    var i = pos + 1;
    if (i >= input.length) return null;
    if (!_isAsciiLetter(input.codeUnitAt(i))) return input[i];
    final start = i;
    while (i < input.length && _isAsciiLetter(input.codeUnitAt(i))) {
      i += 1;
    }
    return input.substring(start, i);
  }

  String _readCommand() {
    pos += 1; // skip backslash
    if (_atEnd) return '';
    if (!_isAsciiLetter(input.codeUnitAt(pos))) {
      final ch = input[pos];
      pos += 1;
      return ch;
    }
    final start = pos;
    while (!_atEnd && _isAsciiLetter(input.codeUnitAt(pos))) {
      pos += 1;
    }
    return input.substring(start, pos);
  }

  StudioMathNode? _parseAtom(List<StudioMathNode> preceding) {
    _skipWhitespace();
    if (_atEnd) return null;
    final ch = input[pos];

    if (ch == '{') {
      pos += 1;
      return _parseSequence(stopAtBrace: true);
    }
    if (ch == '\\') {
      return _parseCommand(preceding);
    }
    if (_isAsciiDigit(ch.codeUnitAt(0))) {
      final start = pos;
      while (!_atEnd && (_isAsciiDigit(input.codeUnitAt(pos)) || input[pos] == '.')) {
        pos += 1;
      }
      return StudioMathText(input.substring(start, pos));
    }
    if (_isAsciiLetter(ch.codeUnitAt(0))) {
      pos += 1;
      return StudioMathText(ch, italic: true);
    }
    pos += 1;
    if (ch == '-' || ch == '+') {
      final unary = _isUnaryPosition(preceding);
      return StudioMathText(ch == '-' ? '−' : '+', isOperator: !unary);
    }
    if (ch == '=' || ch == '<' || ch == '>' || ch == ':') {
      return StudioMathText(ch, isOperator: true);
    }
    if (ch == '*') return const StudioMathText('∗', isOperator: true);
    if (ch == '/') return const StudioMathText('/');
    return StudioMathText(ch);
  }

  bool _isUnaryPosition(List<StudioMathNode> preceding) {
    if (preceding.isEmpty) return true;
    final last = preceding.last;
    if (last is StudioMathText) {
      if (last.isOperator || last.isBigOp) return true;
      return const {'(', '[', '{', ',', ';', '∣', '|', '⟨'}.contains(last.text);
    }
    return false;
  }

  StudioMathNode? _parseCommand(List<StudioMathNode> preceding) {
    final cmd = _readCommand();
    if (cmd.isEmpty) return null;

    // Spacing & escaped punctuation commands
    switch (cmd) {
      case ',':
        return const StudioMathSpace(0.17);
      case ':':
        return const StudioMathSpace(0.22);
      case ';':
        return const StudioMathSpace(0.28);
      case '!':
        return const StudioMathSpace(0);
      case ' ':
        return const StudioMathSpace(0.25);
      case 'quad':
        return const StudioMathSpace(0.8);
      case 'qquad':
        return const StudioMathSpace(1.4);
      case '{':
      case '}':
      case '%':
      case r'$':
      case '_':
      case '&':
      case '#':
        return StudioMathText(cmd);
      case '|':
        return const StudioMathText('‖');
    }

    if (_kSizingNoOps.contains(cmd)) return null;

    if (cmd == 'frac' || cmd == 'dfrac' || cmd == 'tfrac' || cmd == 'cfrac') {
      final numNode = _parseRequiredArg();
      final denNode = _parseRequiredArg();
      return StudioMathFrac(numNode, denNode);
    }
    if (cmd == 'binom' || cmd == 'dbinom' || cmd == 'tbinom') {
      final top = _parseRequiredArg();
      final bottom = _parseRequiredArg();
      return StudioMathDelimiter('(', ')', StudioMathFrac(top, bottom, showBar: false));
    }
    if (cmd == 'sqrt') {
      final opt = _readOptionalBracketArg();
      final idxNode = opt != null && opt.trim().isNotEmpty ? parseStudioLatexMath(opt) : null;
      final radNode = _parseRequiredArg();
      return StudioMathSqrt(radNode, index: idxNode);
    }
    if (cmd == 'left') {
      final leftDelim = _readDelimiterToken();
      final body = _parseSequence(stopAtRight: true);
      var rightDelim = '';
      if (_peekCommand() == 'right') {
        _readCommand();
        rightDelim = _readDelimiterToken();
      }
      return StudioMathDelimiter(leftDelim, rightDelim, body);
    }
    if (cmd == 'right') {
      _readDelimiterToken();
      return null;
    }
    if (cmd == 'begin') {
      final env = _readRawBraceArg().trim();
      return _parseEnvironment(env);
    }
    if (cmd == 'end') {
      _readRawBraceArg();
      return null;
    }
    if (cmd == 'color' || cmd == 'textcolor') {
      _readRawBraceArg(); // skip color specification
      if (cmd == 'textcolor') return _parseRequiredArg();
      return null;
    }
    if (_kAccentCommands.containsKey(cmd)) {
      final body = _parseRequiredArg();
      return StudioMathAccent(_kAccentCommands[cmd]!, body);
    }
    if (_kTextStyleCommands.contains(cmd)) {
      final raw = _readRawBraceArg();
      final clean = raw.replaceAll(r'\{', '{').replaceAll(r'\}', '}').replaceAll(r'\%', '%');
      if (cmd == 'mathbb') {
        final mapped = clean.split('').map((c) => _kBlackboardBold[c] ?? c).join('');
        return StudioMathText(mapped);
      }
      final isBold = cmd == 'mathbf' || cmd == 'textbf' || cmd == 'boldsymbol' || cmd == 'bm';
      final isItalic = cmd == 'mathit' || cmd == 'textit';
      return StudioMathText(clean, bold: isBold, italic: isItalic);
    }
    if (_kBigOperators.containsKey(cmd)) {
      return StudioMathText(_kBigOperators[cmd]!, isBigOp: true);
    }
    if (_kUprightFunctions.contains(cmd)) {
      return StudioMathText(cmd);
    }
    if (_kLatexSymbols.containsKey(cmd)) {
      final sym = _kLatexSymbols[cmd]!;
      return StudioMathText(sym, isOperator: _kBinaryOperatorSymbols.contains(cmd));
    }
    // Graceful fallback: emit plain identifier without crashing or leaking raw braces.
    return StudioMathText(cmd);
  }

  String _readDelimiterToken() {
    _skipWhitespace();
    if (_atEnd) return '';
    if (input[pos] == '\\') {
      final cmd = _readCommand();
      return switch (cmd) {
        '{' => '{',
        '}' => '}',
        '|' => '‖',
        'langle' => '⟨',
        'rangle' => '⟩',
        'lfloor' => '⌊',
        'rfloor' => '⌋',
        'lceil' => '⌈',
        'rceil' => '⌉',
        'vert' => '|',
        'Vert' => '‖',
        'lbrace' => '{',
        'rbrace' => '}',
        'lbrack' => '[',
        'rbrack' => ']',
        _ => cmd,
      };
    }
    final ch = input[pos];
    pos += 1;
    return ch == '.' ? '' : ch;
  }

  StudioMathNode _parseEnvironment(String env) {
    if (env == 'array') {
      _skipWhitespace();
      if (!_atEnd && input[pos] == '{') _readRawBraceArg();
    }
    final rows = _parseGrid(stopAtEndEnv: true, envName: env);
    final (left, right, alignPairs) = switch (env) {
      'pmatrix' => ('(', ')', false),
      'bmatrix' => ('[', ']', false),
      'Bmatrix' => ('{', '}', false),
      'vmatrix' => ('|', '|', false),
      'Vmatrix' => ('‖', '‖', false),
      'cases' => ('{', '', false),
      'aligned' || 'align' || 'align*' || 'split' => ('', '', true),
      _ => ('', '', false),
    };
    return StudioMathMatrix(rows, left: left, right: right, alignPairs: alignPairs);
  }
}

StudioMathNode _collapseNodes(List<StudioMathNode> nodes) {
  if (nodes.isEmpty) return const StudioMathRow([]);
  if (nodes.length == 1) return nodes.first;
  return StudioMathRow(nodes);
}

bool _isEmptyNode(StudioMathNode node) {
  if (node is StudioMathRow) return node.children.every(_isEmptyNode);
  if (node is StudioMathText) return node.text.isEmpty;
  return false;
}

bool _isAsciiLetter(int c) => (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
bool _isAsciiDigit(int c) => c >= 48 && c <= 57;

String? _mapScriptChars(String raw, Map<String, String> table) {
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final mapped = table[raw[i]];
    if (mapped == null) return null;
    buf.write(mapped);
  }
  return buf.toString();
}

bool _isSimpleUnicodeAtom(String s) {
  if (s.runes.length <= 1) return true;
  return RegExp(r'^[0-9]+$').hasMatch(s);
}

String _formatMathNodeToUnicode(StudioMathNode node) {
  return switch (node) {
    StudioMathText(:final text, :final isOperator) =>
      isOperator ? ' ${text == '−' ? '-' : text} ' : (text == '−' ? '-' : text),
    StudioMathSpace(:final em) => em > 0 ? ' ' : '',
    StudioMathRow(:final children) => _formatRowToUnicode(children),
    StudioMathFrac(:final numerator, :final denominator, :final showBar) => () {
        final nRaw = _formatMathNodeToUnicode(numerator).trim();
        final dRaw = _formatMathNodeToUnicode(denominator).trim();
        if (!showBar) return '$nRaw, $dRaw';
        final n = _isSimpleUnicodeAtom(nRaw) ? nRaw : '($nRaw)';
        final d = _isSimpleUnicodeAtom(dRaw) ? dRaw : '($dRaw)';
        return '$n/$d';
      }(),
    StudioMathSqrt(:final radicand, :final index) => () {
        final inner = _formatMathNodeToUnicode(radicand).trim();
        final body = _isSimpleUnicodeAtom(inner) ? inner : '($inner)';
        if (index == null) return '√$body';
        final idxRaw = _formatMathNodeToUnicode(index).trim();
        final idxSup = _mapScriptChars(idxRaw, _kSuperscripts) ?? idxRaw;
        return '$idxSup√$body';
      }(),
    StudioMathScripts(:final base, :final sup, :final sub) => () {
        final baseStr = _formatMathNodeToUnicode(base).trim();
        final buf = StringBuffer(baseStr);
        if (sub != null) {
          final subRaw = _formatMathNodeToUnicode(sub).replaceAll(' ', '');
          buf.write(_mapScriptChars(subRaw, _kSubscripts) ?? '_($subRaw)');
        }
        if (sup != null) {
          final supRaw = _formatMathNodeToUnicode(sup).replaceAll(' ', '');
          buf.write(_mapScriptChars(supRaw, _kSuperscripts) ?? '^($supRaw)');
        }
        return buf.toString();
      }(),
    StudioMathDelimiter(:final left, :final right, :final body) =>
      '$left${_formatMathNodeToUnicode(body).trim()}$right',
    StudioMathAccent(:final kind, :final body) => () {
        final inner = _formatMathNodeToUnicode(body).trim();
        return switch (kind) {
          'vec' => '$inner⃗',
          'hat' => '$inner̂',
          'tilde' => '$inner̃',
          'overline' => '$inner̄',
          'dot' => '$inneṙ',
          'ddot' => '$inner̈',
          _ => inner,
        };
      }(),
    StudioMathMatrix(:final rows, :final left, :final right) => () {
        final rowStrings = rows
            .map((row) => row.map(_formatMathNodeToUnicode).map((s) => s.trim()).where((s) => s.isNotEmpty).join(', '))
            .where((s) => s.isNotEmpty)
            .join('; ');
        return '$left$rowStrings$right';
      }(),
  };
}

String _formatRowToUnicode(List<StudioMathNode> children) {
  final buf = StringBuffer();
  StudioMathNode? prev;
  for (final child in children) {
    final part = _formatMathNodeToUnicode(child);
    if (prev != null && _needsBigOpSpace(prev, child) && !part.startsWith(' ')) {
      buf.write(' ');
    }
    buf.write(part);
    prev = child;
  }
  return buf.toString();
}

bool _needsBigOpSpace(StudioMathNode prev, StudioMathNode next) {
  final prevIsBig = (prev is StudioMathText && prev.isBigOp) ||
      (prev is StudioMathScripts && prev.base is StudioMathText && (prev.base as StudioMathText).isBigOp);
  if (!prevIsBig) return false;
  if (next is StudioMathSpace) return false;
  return !(next is StudioMathText && next.isOperator);
}

/// Converts offline LaTeX expressions (including nested braces) into clean Unicode math text.
String formatStudioLatexToUnicode(String latex) {
  final trimmed = latex.trim();
  if (trimmed.isEmpty) return '';
  final raw = _formatMathNodeToUnicode(parseStudioLatexMath(trimmed));
  return raw.replaceAll(RegExp(r'[ \t]{2,}'), ' ').trim();
}
