# PCA Deprivation Analysis: Interpretation Note

This analysis uses principal component analysis on the seven IoD 2025 domain scores: income, employment, education, health, crime, barriers to housing/services and living environment.

PC1 explains 60.6% of the cross-LSOA variation in standardised domain scores. It is direction-adjusted so higher PC1 values align with higher headline IMD scores.
PC2 explains 16.8% of variation. It is driven mainly by housing/services barriers and living environment, and is only weakly correlated with the headline IMD score.
PC3 explains 12.5% of variation. It sharply contrasts living environment (loading 0.712) against housing/services barriers (loading -0.617).

## Official-weight comparison

The official IMD weights are income 22.5%, employment 22.5%, education 13.5%, health 13.5%, crime 9.3%, housing/services barriers 9.3% and living environment 9.3%. The PCA comparison uses squared PC1 loadings from standardised domain scores, so it is not a reconstruction of the official IMD, which uses transformed domain scores. The comparison is useful because it shows what the data covariance structure emphasises relative to the official normative weighting scheme.

PC1 is highly correlated with the headline IMD score (r = 0.977), but its domain contributions differ from official weights: crime, health and education contribute more to PC1 than their official weights, while housing/services barriers contribute very little to PC1.

## Sensitivity and stability

PC1 is stable across winsorised scores (correlation with baseline PC1 = 0.999) and rank-percentile scores (0.97). Leave-one-domain-out checks also preserve the broad PC1 dimension.
Bootstrap loading intervals are narrow, suggesting the PC1-PC3 loadings are not artefacts of a small number of observations.

## PC2 policy-discordance finding

5033 LSOAs sit in the top PC2 quintile while falling outside the two most deprived IMD deciles. These are the places where PC2 most clearly changes the policy story relative to the headline IMD: they are not top-quintile IMD areas, but have deprivation profiles dominated by housing/services barriers and living environment.

The strongest PC1 loadings are:
- Employment: 0.467
- Income: 0.46
- Health: 0.439
- Education: 0.437

Application phrasing:

Rather than accepting the headline IMD score as a neutral summary, I used PCA on the seven official deprivation domains to test whether the data contained latent structures that the index compresses. PC1 captured broad deprivation intensity and was highly correlated with IMD, but PC2 and PC3 exposed distinct housing, access and living-environment structures. Sensitivity checks, leave-one-domain-out tests and bootstrap loading intervals showed that these patterns were stable rather than artefacts of one specification. Mapping high-PC2 areas outside the most deprived IMD quintile showed how a different operational definition can change which places a policymaker inspects first.
