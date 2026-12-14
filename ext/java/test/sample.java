package dev.example.shapes;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.function.Function;

/**
 * Shapes and their areas.
 * A doc comment over lines, with a {@code tag}.
 */
public final class Shapes {
    public static final int MAX_SHAPES = 1_000_000;
    private static final long MASK = 0xFFFF_FFFFL | 0b1010_1010 | 017;
    private static final double EPSILON = 1.5e-3 + 2.0f + 1e10d;
    private static final char[] QUOTES = { 'a', '\n', '\'', '\\', '"', '\u0041' };

    static final String USAGE = """
        usage: shapes [options]
          -n "count"   how many \
        // not a comment
        """;

    @FunctionalInterface
    public interface Visitor<R> {
        R visit(Shape shape);
    }

    public sealed interface Shape permits Circle, Square {}
    public record Circle(double radius) implements Shape {}
    public record Square(double side) implements Shape {}

    @Retention(RetentionPolicy.RUNTIME)
    public @interface Unit { String value() default "cm"; }

    private final List<Shape> shapes = new ArrayList<>();
    private volatile boolean dirty; // set on every add

    @SuppressWarnings({"unchecked", "rawtypes"})
    public <T extends Shape> T add(T shape) {
        if (shapes.size() >= MAX_SHAPES) throw new IllegalStateException("full: " + shapes.size());
        shapes.add(shape);
        dirty = true;
        return shape;
    }

    @Override
    public String toString() {
        var out = new StringBuilder("shapes \"all\":");
        for (Shape s : shapes) out.append(' ').append(area(s));
        return out.toString();
    }

    static double area(Shape shape) {
        return switch (shape) {
            case Circle c when c.radius() > 0 -> Math.PI * c.radius() * c.radius();
            case Circle c -> 0;
            case Square s -> { double side = s.side(); yield side * side; }
        };
    }

    public static void main(String[] args) throws Exception {
        Function<Shape, Double> f = Shapes::area;
        Map<String, Integer> counts = Map.of("circle", 1, "square", 2);
        int n = args.length > 0 ? Integer.parseInt(args[0]) : (int) (MASK >>> 28);
        /* inline */ System.out.printf("%d %s %.2f%n", n, counts, f.apply(new Circle(1.5)));
    }
}
