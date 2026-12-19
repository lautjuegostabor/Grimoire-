#include "WordScore.h"
#include <math.h>

// Scores compare short repair candidates. Abstain if alternatives are too close.
double grafitoWordScore(int rank, int frequency, int pairCount, double edgeEvidence, int accentOnly) {
    return 2.8 / (1.0 + 0.25 * rank) + 0.30 * log1p(frequency)
        + 1.35 * log1p(pairCount) + 1.75 * edgeEvidence + 0.65 * accentOnly;
}

int grafitoMayReplace(double best, double runnerUp, int recognized, int explicitlyContextual) {
    return (!recognized || explicitlyContextual) && best >= 3.4 && best - runnerUp >= 0.85;
}
