process STRAINPHLAN_TREEPAIRWISEDIST {
    tag "$clade"
    label 'process_single'

    input:
    tuple   val(clade), path(tree)

    output:
    tuple val(clade), path("strainphlan_output/$clade/*_nGD.tsv")   , emit: dist
    tuple val("${task.process}"), val('python'), eval('python --version 2>&1 | cut -d " " -f2'), topic: versions

    script:
    """
    mkdir -p strainphlan_output
    mkdir -p strainphlan_output/$clade

    tree_pairwisedists.py \\
        -n $tree \\
        strainphlan_output/$clade/${clade}_nGD.tsv
    """

    stub:
    """
    mkdir -p strainphlan_output/${clade}
    touch strainphlan_output/${clade}/${clade}_nGD.tsv
    """
}
