<?php
declare(strict_types=1);

namespace App\Shapes;

use App\Contracts\{Shape, HasArea as Measured};
use InvalidArgumentException;

// a line comment with a "quote" and a /* that opens nothing
# the other kind of line comment, with a $variable
/**
 * A doc comment that runs on,
 * with a // and a 'quote' inside.
 */ const MAX_SIDES = 0xFF_FF + 0b1010 + 0o17;
define('RATE', 1_000.5e-3 + 2E+10 + .5);

enum Unit: string
{
    case Millimetre = 'mm';
    case Metre = 'm';

    public function factor(): float
    {
        return match ($this) {
            self::Millimetre => 0.001,
            default => 1.0,
        };
    }
}

#[Attribute]
#[Route('/shapes', methods: ['GET'])]
final class Polygon extends Base implements Shape, Measured
{
    use Describes;

    private static int $made = 0;
    public const KIND = 'polygon';

    public function __construct(
        private readonly array $sides,
        protected ?string $name = null,
        public Unit|string $unit = Unit::Metre,
    ) {
        if (count($sides) > MAX_SIDES || empty($sides)) {
            throw new InvalidArgumentException("too many sides: {$this->name} has \"" . count($sides) . '\'s');
        }
        self::$made++;
        parent::__construct(__CLASS__);
    }

    public function area(): float|int
    {
        $total = array_sum(array_map(fn(float $s): float => $s ** 2, $this->sides));
        return $total / 2 * $this->unit->factor();
    }

    public function list(?callable $match = null): array
    {
        return $match ? array_filter($this->sides, $match) : $this->parent->list();
    }

    public static function parse(string $json, bool $strict = TRUE): ?static
    {
        $data = json_decode($json, true, flags: JSON_THROW_ON_ERROR) ?? [];
        foreach ($data as $key => &$value) {
            if (!is_numeric($value) and $strict) continue;
            $$key = (float) $value;
        }
        $db = new PDO('sqlite::memory:');
        $rows = $db->query('select * from shapes where kind = "polygon"')?->fetchAll() ?: [];
        return isset($data['sides']) ? new static($data['sides'], name: `hostname`) : null;
    }
}

$text = <<<EOT
A heredoc is read as code, so this text isn't a string
and for $text the words if and print are colored.
EOT;
echo sprintf("%s: %05.2f\n", Polygon::KIND, (new Polygon([1.5, 2]))->area()), PHP_EOL;
?>
<p class="note">After the closing tag the page is read as PHP still.</p>
<p><?= $text ?></p>
