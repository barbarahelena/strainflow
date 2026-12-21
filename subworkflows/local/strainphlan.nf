//
// Strainphlan: consensus markers, strainphlan, extract consensus markers, strainphlan, ngd, threshold, concat tables
//

include { STRAINPHLAN_MAKEDB                            } from '../../modules/local/strainphlan/makedb.nf'
include { STRAINPHLAN_SAMPLETOMARKERS                   } from '../../modules/local/strainphlan/sampletomarkers.nf'
include { STRAINPHLAN_GETSGB                            } from '../../modules/local/strainphlan/getsgb.nf'
include { STRAINPHLAN_STRAINPHLAN                       } from '../../modules/local/strainphlan/strainphlan.nf'
include { STRAINPHLAN_EXTRACTMARKERS                    } from '../../modules/local/strainphlan/extractmarkers.nf'
include { STRAINPHLAN_TREEPAIRWISEDIST                  } from '../../modules/local/strainphlan/treepairwisedist.nf'
include { STRAINPHLAN_CALCULATETHRESHOLD                } from '../../modules/local/strainphlan/calculatethreshold.nf'
include { STRAINPHLAN_MERGETABLES                       } from '../../modules/local/strainphlan/mergetables.nf'

workflow STRAINPHLAN {
    take:
    metaphlan_index
    metaphlan_db
    sambz
    samplesheet
    metaphlan_table
    sample_with_n_markers
    marker_in_n_samples
    sample_markers_filter
    phylophlan_mode
    mutation_rates

    main:
    //
    // Use the MetaPhlAn database given with --metaphlan_db, or download the one named by --metaphlan_index
    //
    ch_db = channel.empty()
    if (metaphlan_db) {
        ch_db = channel.value(file(metaphlan_db, checkIfExists: true))
    } else {
        STRAINPHLAN_MAKEDB( metaphlan_index )
        ch_db = STRAINPHLAN_MAKEDB.out.db
    }

    STRAINPHLAN_SAMPLETOMARKERS(
        sambz,
        ch_db
    )

    ch_markers = STRAINPHLAN_SAMPLETOMARKERS.out.markers.collect { _meta, markers -> markers }
    // ch_markers.view()

    STRAINPHLAN_GETSGB (
        ch_markers,
        ch_db
    )

    if(STRAINPHLAN_GETSGB.out.clades){
        ch_clades = STRAINPHLAN_GETSGB.out.clades
            .splitCsv( header: true, sep: '\t' )
            .map { row -> [row.Clade] }
            .flatten()

        STRAINPHLAN_EXTRACTMARKERS (
            ch_clades,
            ch_db
        )

        STRAINPHLAN_STRAINPHLAN(
            ch_markers,
            STRAINPHLAN_EXTRACTMARKERS.out.dbmarkers,
            ch_db,
            sample_with_n_markers,
            marker_in_n_samples,
            sample_markers_filter,
            phylophlan_mode,
            mutation_rates
        )

        STRAINPHLAN_TREEPAIRWISEDIST(
            STRAINPHLAN_STRAINPHLAN.out.tree
        )

        clade_info = STRAINPHLAN_STRAINPHLAN.out.info
            .join(STRAINPHLAN_STRAINPHLAN.out.aln)
            .join(STRAINPHLAN_TREEPAIRWISEDIST.out.dist)

        STRAINPHLAN_CALCULATETHRESHOLD(
            clade_info,
            samplesheet,
            metaphlan_table,
        )

        ch_sharing = STRAINPHLAN_CALCULATETHRESHOLD.out.sharing.collect()
        ch_thresholds = STRAINPHLAN_CALCULATETHRESHOLD.out.thresholds.collect()

        STRAINPHLAN_MERGETABLES(
            ch_sharing,
            ch_thresholds
        )
    }
}

