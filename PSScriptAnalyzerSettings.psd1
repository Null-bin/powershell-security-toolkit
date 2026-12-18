@{
    Severity     = @('Error', 'Warning')
    ExcludeRules = @(
        'PSAvoidUsingWriteHost',     # saída colorida intencional nos scripts interativos de IR
        'PSReviewUnusedParameter'    # falso positivo com parâmetros usados em escopo de script
    )
}
