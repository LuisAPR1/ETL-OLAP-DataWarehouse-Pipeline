/*
 * top_n_piechart.groovy
 * ---------------------
 * Post-processing script attached to the PRD pie chart in the
 * "Counties Above One Billion - 2025" report.
 *
 * Keeps the Top-N slices intact and aggregates the remainder into
 * a single "Others" slice that is slightly pulled out of the chart
 * so it is visually distinct.
 */

import org.jfree.chart.JFreeChart
import org.jfree.chart.plot.PiePlot
import org.jfree.data.general.DefaultPieDataset

int N = 5  // top N slices to keep

JFreeChart jc = chart as JFreeChart
PiePlot plot  = jc.getPlot() as PiePlot
def ds        = plot.getDataset()

// Build a (key, value) list sorted desc; guard against non-Number cells
def items = ds.getKeys().collect { k ->
    def v = ds.getValue(k)
    double n = (v instanceof Number) ? ((Number) v).doubleValue()
              : (v ? v.toString().replace(",", ".") as double : 0d)
    [k.toString(), n]
}.sort { -it[1] }

if (items.size() <= N) return jc

def top    = items.take(N)
double rem = items.drop(N).sum { it[1] } as double

def nds = new DefaultPieDataset()
top.each { nds.setValue(it[0], it[1]) }
if (rem > 0d) nds.setValue("Others", rem)

plot.setDataset(nds)
try { plot.setExplodePercent("Others", 0.12 as double) } catch (ignored) {}

return jc
