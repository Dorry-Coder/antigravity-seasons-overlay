using System;
using System.Windows;
using System.Windows.Media;

namespace AgySeasonsOverlay
{
    internal sealed class SeasonAssets
    {
        // Winter Snow resources (4 visual tiers)
        public readonly StreamGeometry SnowCrystalGeo;
        public readonly StreamGeometry SnowStarGeo;
        public readonly Pen SnowCrystalPen;
        public readonly Pen SnowStarPen;
        public readonly RadialGradientBrush SnowCrystalFillBrush;
        public readonly RadialGradientBrush SnowAuraBrush;
        public readonly RadialGradientBrush[] SnowDropBrushes;
        public readonly SolidColorBrush SnowDustBrush;
        public readonly LinearGradientBrush FrostBandBrush;

        // Spring Sakura resources (2 petals + pollen motes)
        public readonly StreamGeometry SakuraGeoA;
        public readonly StreamGeometry SakuraGeoB;
        public readonly LinearGradientBrush[] SakuraBrushes;
        public readonly Pen SakuraEdgePen;
        public readonly RadialGradientBrush SakuraMoteBrush;

        // Summer Firefly resources (outer halo + core + trail)
        public readonly RadialGradientBrush[] FireflyHaloBrushes;
        public readonly RadialGradientBrush FireflyCoreBrush;

        // Autumn Leaf resources (5-lobe maple + ginkgo fan)
        public readonly StreamGeometry MapleLeafGeo;
        public readonly StreamGeometry GinkgoLeafGeo;
        public readonly LinearGradientBrush[] LeafBrushes;
        public readonly Pen LeafEdgePen;

        public SeasonAssets()
        {
            // --- Winter Snow ---
            SnowCrystalGeo = BuildDendriticSnowflakeGeometry(8.5);
            SnowCrystalGeo.Freeze();

            SnowStarGeo = BuildStarburstSnowflakeGeometry(7.2);
            SnowStarGeo.Freeze();

            SnowCrystalPen = new Pen(new SolidColorBrush(Color.FromArgb(228, 245, 252, 255)), 0.95);
            SnowCrystalPen.StartLineCap = PenLineCap.Round;
            SnowCrystalPen.EndLineCap = PenLineCap.Round;
            SnowCrystalPen.LineJoin = PenLineJoin.Round;
            SnowCrystalPen.Freeze();

            SnowStarPen = new Pen(new SolidColorBrush(Color.FromArgb(120, 255, 255, 255)), 0.45);
            SnowStarPen.LineJoin = PenLineJoin.Round;
            SnowStarPen.Freeze();

            SnowCrystalFillBrush = CreateRadialBrush(
                Color.FromArgb(245, 255, 255, 255),
                Color.FromArgb(200, 220, 242, 255),
                Color.FromArgb(120, 184, 224, 255));

            SnowAuraBrush = CreateRadialBrush(
                Color.FromArgb(110, 232, 246, 255),
                Color.FromArgb(45, 200, 232, 255),
                Color.FromArgb(0, 200, 232, 255));

            SnowDropBrushes = new RadialGradientBrush[2];
            SnowDropBrushes[0] = CreateTightSnowdropBrush(
                Color.FromArgb(245, 255, 255, 255),
                Color.FromArgb(215, 234, 248, 255),
                Color.FromArgb(64, 196, 228, 255));
            SnowDropBrushes[1] = CreateTightSnowdropBrush(
                Color.FromArgb(225, 245, 250, 255),
                Color.FromArgb(180, 214, 238, 255),
                Color.FromArgb(45, 184, 222, 252));

            SnowDustBrush = new SolidColorBrush(Color.FromArgb(220, 242, 250, 255));
            SnowDustBrush.Freeze();

            FrostBandBrush = new LinearGradientBrush(
                Color.FromArgb(0, 228, 244, 255),
                Color.FromArgb(22, 228, 244, 255),
                new Point(0, 0),
                new Point(0, 1));
            FrostBandBrush.Freeze();

            // --- Spring Sakura ---
            SakuraGeoA = BuildSakuraGeometryA();
            SakuraGeoA.Freeze();

            SakuraGeoB = BuildSakuraGeometryB();
            SakuraGeoB.Freeze();

            SakuraBrushes = new LinearGradientBrush[3];
            SakuraBrushes[0] = CreateLinearBrush(Color.FromArgb(238, 255, 236, 244), Color.FromArgb(210, 255, 178, 208));
            SakuraBrushes[1] = CreateLinearBrush(Color.FromArgb(235, 255, 246, 250), Color.FromArgb(204, 255, 198, 222));
            SakuraBrushes[2] = CreateLinearBrush(Color.FromArgb(228, 255, 214, 230), Color.FromArgb(196, 238, 146, 182));

            SakuraEdgePen = new Pen(new SolidColorBrush(Color.FromArgb(80, 255, 247, 250)), 0.55);
            SakuraEdgePen.Freeze();

            SakuraMoteBrush = CreateRadialBrush(
                Color.FromArgb(235, 255, 240, 248),
                Color.FromArgb(140, 255, 192, 218),
                Color.FromArgb(0, 255, 192, 218));

            // --- Summer Fireflies ---
            FireflyHaloBrushes = new RadialGradientBrush[2];
            FireflyHaloBrushes[0] = CreateRadialBrush(
                Color.FromArgb(170, 224, 255, 145),
                Color.FromArgb(80, 186, 255, 108),
                Color.FromArgb(0, 160, 255, 85));
            FireflyHaloBrushes[1] = CreateRadialBrush(
                Color.FromArgb(170, 255, 230, 130),
                Color.FromArgb(80, 255, 204, 90),
                Color.FromArgb(0, 255, 184, 58));

            FireflyCoreBrush = CreateRadialBrush(
                Color.FromArgb(255, 255, 255, 244),
                Color.FromArgb(224, 255, 248, 200),
                Color.FromArgb(0, 255, 232, 144));

            // --- Autumn Leaves ---
            MapleLeafGeo = BuildMapleLeafGeometry();
            MapleLeafGeo.Freeze();

            GinkgoLeafGeo = BuildGinkgoLeafGeometry();
            GinkgoLeafGeo.Freeze();

            LeafBrushes = new LinearGradientBrush[4];
            LeafBrushes[0] = CreateLinearBrush(Color.FromArgb(232, 238, 92, 62), Color.FromArgb(204, 178, 44, 36));
            LeafBrushes[1] = CreateLinearBrush(Color.FromArgb(232, 248, 152, 68), Color.FromArgb(204, 208, 96, 32));
            LeafBrushes[2] = CreateLinearBrush(Color.FromArgb(232, 248, 204, 74), Color.FromArgb(204, 216, 152, 30));
            LeafBrushes[3] = CreateLinearBrush(Color.FromArgb(224, 212, 104, 58), Color.FromArgb(196, 144, 56, 32));

            LeafEdgePen = new Pen(new SolidColorBrush(Color.FromArgb(64, 255, 232, 196)), 0.5);
            LeafEdgePen.Freeze();
        }

        private static StreamGeometry BuildDendriticSnowflakeGeometry(double radius)
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                for (int k = 0; k < 6; k++)
                {
                    double a = k * Math.PI / 3.0;
                    double cos = Math.Cos(a);
                    double sin = Math.Sin(a);

                    ctx.BeginFigure(new Point(0, 0), false, false);
                    ctx.LineTo(new Point(cos * radius, sin * radius), true, false);

                    double[] stations = new double[] { 0.46, 0.74 };
                    double[] twigLens = new double[] { radius * 0.34, radius * 0.24 };
                    for (int s = 0; s < stations.Length; s++)
                    {
                        double bx = cos * (radius * stations[s]);
                        double by = sin * (radius * stations[s]);
                        double a1 = a + Math.PI * 0.28;
                        double a2 = a - Math.PI * 0.28;

                        ctx.BeginFigure(new Point(bx, by), false, false);
                        ctx.LineTo(new Point(bx + Math.Cos(a1) * twigLens[s], by + Math.Sin(a1) * twigLens[s]), true, false);

                        ctx.BeginFigure(new Point(bx, by), false, false);
                        ctx.LineTo(new Point(bx + Math.Cos(a2) * twigLens[s], by + Math.Sin(a2) * twigLens[s]), true, false);
                    }
                }

                double hexR = radius * 0.24;
                ctx.BeginFigure(new Point(hexR, 0), false, true);
                for (int k = 1; k < 6; k++)
                {
                    double a = k * Math.PI / 3.0;
                    ctx.LineTo(new Point(Math.Cos(a) * hexR, Math.Sin(a) * hexR), true, false);
                }
            }
            return geo;
        }

        private static StreamGeometry BuildStarburstSnowflakeGeometry(double radius)
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                double innerR = radius * 0.22;
                ctx.BeginFigure(new Point(radius, 0), true, true);
                for (int i = 1; i < 12; i++)
                {
                    double a = i * Math.PI / 6.0;
                    double r = (i % 2 == 0) ? radius : innerR;
                    ctx.LineTo(new Point(Math.Cos(a) * r, Math.Sin(a) * r), true, true);
                }
            }
            return geo;
        }

        private static StreamGeometry BuildSakuraGeometryA()
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                ctx.BeginFigure(new Point(-5.8, 0.2), true, true);
                ctx.BezierTo(new Point(-3.6, -4.6), new Point(2.2, -4.8), new Point(6.0, -1.6), true, true);
                ctx.LineTo(new Point(3.8, 0.0), true, true);
                ctx.LineTo(new Point(6.0, 1.6), true, true);
                ctx.BezierTo(new Point(2.2, 4.8), new Point(-3.6, 4.6), new Point(-5.8, 0.2), true, true);
            }
            return geo;
        }

        private static StreamGeometry BuildSakuraGeometryB()
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                ctx.BeginFigure(new Point(-5.5, 0.4), true, true);
                ctx.BezierTo(new Point(-2.2, -3.2), new Point(3.0, -3.0), new Point(5.6, -0.6), true, true);
                ctx.LineTo(new Point(4.0, 0.3), true, true);
                ctx.BezierTo(new Point(2.0, 2.4), new Point(-2.6, 2.5), new Point(-5.5, 0.4), true, true);
            }
            return geo;
        }

        private static StreamGeometry BuildMapleLeafGeometry()
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                ctx.BeginFigure(new Point(0.0, 7.6), true, true);
                ctx.LineTo(new Point(0.6, 4.4), true, true);
                ctx.LineTo(new Point(4.6, 5.0), true, true);
                ctx.LineTo(new Point(3.8, 2.2), true, true);
                ctx.LineTo(new Point(7.4, 0.2), true, true);
                ctx.LineTo(new Point(4.4, -1.2), true, true);
                ctx.LineTo(new Point(5.6, -4.4), true, true);
                ctx.LineTo(new Point(2.2, -3.4), true, true);
                ctx.LineTo(new Point(0.0, -7.8), true, true);
                ctx.LineTo(new Point(-2.2, -3.4), true, true);
                ctx.LineTo(new Point(-5.6, -4.4), true, true);
                ctx.LineTo(new Point(-4.4, -1.2), true, true);
                ctx.LineTo(new Point(-7.4, 0.2), true, true);
                ctx.LineTo(new Point(-3.8, 2.2), true, true);
                ctx.LineTo(new Point(-4.6, 5.0), true, true);
                ctx.LineTo(new Point(-0.6, 4.4), true, true);
            }
            return geo;
        }

        private static StreamGeometry BuildGinkgoLeafGeometry()
        {
            StreamGeometry geo = new StreamGeometry();
            using (StreamGeometryContext ctx = geo.Open())
            {
                ctx.BeginFigure(new Point(0.0, 6.2), true, true);
                ctx.LineTo(new Point(0.5, 2.8), true, true);
                ctx.BezierTo(new Point(3.8, 1.4), new Point(6.6, -1.8), new Point(5.8, -4.6), true, true);
                ctx.BezierTo(new Point(3.6, -6.2), new Point(1.2, -5.6), new Point(0.3, -3.2), true, true);
                ctx.LineTo(new Point(0.0, -4.4), true, true);
                ctx.LineTo(new Point(-0.3, -3.2), true, true);
                ctx.BezierTo(new Point(-1.2, -5.6), new Point(-3.6, -6.2), new Point(-5.8, -4.6), true, true);
                ctx.BezierTo(new Point(-6.6, -1.8), new Point(-3.8, 1.4), new Point(-0.5, 2.8), true, true);
            }
            return geo;
        }

        private static RadialGradientBrush CreateRadialBrush(Color center, Color mid, Color edge)
        {
            RadialGradientBrush b = new RadialGradientBrush();
            b.GradientStops.Add(new GradientStop(center, 0.0));
            b.GradientStops.Add(new GradientStop(mid, 0.48));
            b.GradientStops.Add(new GradientStop(edge, 1.0));
            b.Freeze();
            return b;
        }

        private static RadialGradientBrush CreateTightSnowdropBrush(Color core, Color mid, Color edge)
        {
            RadialGradientBrush b = new RadialGradientBrush();
            b.GradientStops.Add(new GradientStop(core, 0.0));
            b.GradientStops.Add(new GradientStop(mid, 0.50));
            b.GradientStops.Add(new GradientStop(edge, 0.78));
            b.GradientStops.Add(new GradientStop(Color.FromArgb(0, edge.R, edge.G, edge.B), 1.0));
            b.Freeze();
            return b;
        }

        private static LinearGradientBrush CreateLinearBrush(Color c1, Color c2)
        {
            LinearGradientBrush b = new LinearGradientBrush(c1, c2, new Point(0, 0), new Point(1, 1));
            b.Freeze();
            return b;
        }
    }
}
