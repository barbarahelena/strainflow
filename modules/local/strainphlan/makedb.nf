process STRAINPHLAN_MAKEDB {
    label 'process_medium'
    label 'metaphlan'
    storeDir 'db'

    output:
    path "metaphlan_db"         , emit: db

    script:
    def args = task.ext.args ?: ''

    """
    metaphlan \\
        --install \\
        --nproc $task.cpus \\
        --bowtie2db metaphlan_db \\
        $args
    """

    stub:
    """
    mkdir metaphlan_db
    touch metaphlan_db/mpa_stub.pkl
    """
}
