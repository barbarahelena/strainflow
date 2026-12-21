/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { STRAINPHLAN            } from '../subworkflows/local/strainphlan'
include { MULTIQC                } from '../modules/nf-core/multiqc/main'
include { paramsSummaryMap       } from 'plugin/nf-schema'
include { paramsSummaryMultiqc   } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { workflowVersionToYAML  } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { methodsDescriptionText } from '../subworkflows/local/utils_nfcore_strainflow_pipeline'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

workflow STRAINFLOW {

    take:
    ch_samplesheet // channel: [ val(meta), [ path(sambz) ] ] read in from --input
    ch_metadata    // channel: path(samplesheet), used as sample metadata
    ch_profiles    // channel: path(merged MetaPhlAn table) from --profiles

    main:

    ch_multiqc_files = channel.empty()

    //
    // SUBWORKFLOW: StrainPhlan
    //
    STRAINPHLAN (
        params.metaphlan_index,
        params.metaphlan_db,
        ch_samplesheet,
        ch_metadata,
        ch_profiles,
        params.sample_with_n_markers,
        params.marker_in_n_samples,
        params.sample_markers_filter,
        params.phylophlan_mode,
        params.mutation_rates
    )

    //
    // Collate and save software versions: processes publish [ process, tool, version ] to the 'versions' topic,
    // or a versions.yml when they run an R template (eval outputs only work with Bash scripts)
    //
    ch_collated_versions = channel.topic('versions')
        .flatMap { entry ->
            entry instanceof Path
                ? new org.yaml.snakeyaml.Yaml().load(entry.text).collectMany { process, tools -> tools.collect { tool, version -> [ process, tool, version ] } }
                : [ entry ]
        }
        .map { process, tool, version -> [ process.toString().tokenize(':')[-1], tool.toString(), version.toString() ] }
        .unique()
        .map { process, tool, version -> [ process, "    ${tool}: ${version}" ] }
        .groupTuple()
        .map { process, tool_versions -> "${process}:\n" + tool_versions.sort().join('\n') }
        .mix(channel.of(workflowVersionToYAML()))
        .collectFile(storeDir: "${params.outdir}/pipeline_info", name: 'nf_core_pipeline_software_mqc_versions.yml', sort: true, newLine: true)

    // //
    // // MODULE: MultiQC
    // //
    ch_multiqc_config                     = channel.fromPath("${projectDir}/assets/multiqc_config.yml", checkIfExists: true)
    ch_multiqc_custom_config              = params.multiqc_config ? channel.fromPath(params.multiqc_config, checkIfExists: true) : channel.empty()
    ch_multiqc_logo                       = params.multiqc_logo ? channel.fromPath(params.multiqc_logo, checkIfExists: true) : channel.empty()
    summary_params                        = paramsSummaryMap(parameters_schema: "nextflow_schema.json")
    ch_workflow_summary                   = channel.value(paramsSummaryMultiqc(summary_params))
    ch_multiqc_custom_methods_description = params.multiqc_methods_description ? file(params.multiqc_methods_description, checkIfExists: true) : file("${projectDir}/assets/methods_description_template.yml", checkIfExists: true)
    ch_methods_description                = channel.value(methodsDescriptionText(ch_multiqc_custom_methods_description))
    ch_multiqc_files                      = ch_multiqc_files.mix(ch_workflow_summary.collectFile(name: 'workflow_summary_mqc.yaml'))
    ch_multiqc_files                      = ch_multiqc_files.mix(ch_collated_versions)
    ch_multiqc_files                      = ch_multiqc_files.mix(ch_methods_description.collectFile(name: 'methods_description_mqc.yaml', sort: false))

    MULTIQC (
        ch_multiqc_files.collect(),
        ch_multiqc_config.toList(),
        ch_multiqc_custom_config.toList(),
        ch_multiqc_logo.toList()
    )

    emit:
    multiqc_report = MULTIQC.out.report.toList() // channel: /path/to/multiqc_report.html
}

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
