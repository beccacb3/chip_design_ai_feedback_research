`timescale 1ns/1ps

module tb_REQ_SPECIAL_FUNCTION_REGISTERS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    reg         clk_i;
    reg         rst_i;
    wire        wb_clk_o;
    wire        wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire        iwb_stb_o;
    wire        iwb_we_o;
    wire [1:0]  iwb_sel_o;
    reg  [15:0] iwb_dat_i;
    reg         iwb_ack_i;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0]  dwb_dat_o;
    wire        dwb_stb_o;
    wire        dwb_we_o;
    reg  [7:0]  dwb_dat_i;
    reg         dwb_ack_i;
    reg  [1:0]  int_i;
    reg  [7:6]  inte_i;

    // SFR addresses from DUT parameters
    localparam [15:0] aWDTCON  = 16'hFFD1;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aFSR2L   = 16'hFFD9;
    localparam [15:0] aFSR2H   = 16'hFFDA;
    localparam [15:0] aBSR     = 16'hFFE0;
    localparam [15:0] aFSR1L   = 16'hFFE1;
    localparam [15:0] aFSR1H   = 16'hFFE2;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aFSR0L   = 16'hFFE9;
    localparam [15:0] aFSR0H   = 16'hFFEA;
    localparam [15:0] aPRODL   = 16'hFFF3;
    localparam [15:0] aPRODH   = 16'hFFF4;
    localparam [15:0] aPRNG    = 16'hFFD4;
    localparam [15:0] aTABLAT  = 16'hFFF5;
    localparam [15:0] aTBLPTRL = 16'hFFF6;
    localparam [15:0] aTBLPTRH = 16'hFFF7;
    localparam [15:0] aTBLPTRU = 16'hFFF8;
    localparam [15:0] aPCL     = 16'hFFF9;
    localparam [15:0] aPCLATH  = 16'hFFFA;
    localparam [15:0] aPCLATU  = 16'hFFFB;
    localparam [15:0] aSTKPTR  = 16'hFFFC;
    localparam [15:0] aTOSL    = 16'hFFFD;
    localparam [15:0] aTOSH    = 16'hFFFE;
    localparam [15:0] aTOSU    = 16'hFFFF;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    reg [15:0] instr_mem [0:255];
    integer    instr_init_idx;

    // SFR model registers (mirror DUT SFRs)
    reg [7:0] sfr_wdtcon;
    reg [7:0] sfr_status;
    reg [7:0] sfr_fsr2l;
    reg [7:0] sfr_fsr2h;
    reg [7:0] sfr_bsr;
    reg [7:0] sfr_fsr1l;
    reg [7:0] sfr_fsr1h;
    reg [7:0] sfr_wreg;
    reg [7:0] sfr_fsr0l;
    reg [7:0] sfr_fsr0h;
    reg [7:0] sfr_prodl;
    reg [7:0] sfr_prodh;
    reg [7:0] sfr_prng;
    reg [7:0] sfr_tablat;
    reg [7:0] sfr_tblptrl;
    reg [7:0] sfr_tblptrh;
    reg [7:0] sfr_tblptru;
    reg [7:0] sfr_pcl;
    reg [7:0] sfr_pclath;
    reg [7:0] sfr_pclatu;
    reg [7:0] sfr_stkptr;
    reg [7:0] sfr_tosu;
    reg [7:0] sfr_tosh;
    reg [7:0] sfr_tosl;

    // Expected values for checking
    reg [7:0] exp_wdtcon;
    reg [7:0] exp_status;
    reg [7:0] exp_fsr2l;
    reg [7:0] exp_fsr2h;
    reg [7:0] exp_bsr;
    reg [7:0] exp_fsr1l;
    reg [7:0] exp_fsr1h;
    reg [7:0] exp_wreg;
    reg [7:0] exp_fsr0l;
    reg [7:0] exp_fsr0h;
    reg [7:0] exp_prodl;
    reg [7:0] exp_prodh;
    reg [7:0] exp_prng;
    reg [7:0] exp_tablat;
    reg [7:0] exp_tblptrl;
    reg [7:0] exp_tblptrh;
    reg [7:0] exp_tblptru;
    reg [7:0] exp_pcl;
    reg [7:0] exp_pclath;
    reg [7:0] exp_pclatu;
    reg [7:0] exp_stkptr;
    reg [7:0] exp_tosu;
    reg [7:0] exp_tosh;
    reg [7:0] exp_tosl;

    // Write detection flags
    reg wdtcon_write_seen;
    reg status_write_seen;
    reg fsr2l_write_seen;
    reg fsr2h_write_seen;
    reg bsr_write_seen;
    reg fsr1l_write_seen;
    reg fsr1h_write_seen;
    reg wreg_write_seen;
    reg fsr0l_write_seen;
    reg fsr0h_write_seen;
    reg prodl_write_seen;
    reg prodh_write_seen;
    reg prng_write_seen;
    reg tablat_write_seen;
    reg tblptrl_write_seen;
    reg tblptrh_write_seen;
    reg tblptru_write_seen;
    reg pcl_write_seen;
    reg pclath_write_seen;
    reg pclatu_write_seen;
    reg stkptr_write_seen;
    reg tosu_write_seen;
    reg tosh_write_seen;
    reg tosl_write_seen;

    // Instruction encoding helpers
    function [15:0] encode_movlw(input [7:0] k);
        encode_movlw = {8'h0E, k};
    endfunction

    function [15:0] encode_movwf(input [7:0] addr);
        encode_movwf = {8'h6E, addr};
    endfunction

    function [15:0] encode_movf_w(input [7:0] addr);
        encode_movf_w = {8'h50, addr};
    endfunction

    // Task to initialize instruction memory with NOPs
    task automatic init_instr_mem;
        for (instr_init_idx = 0; instr_init_idx < 256; instr_init_idx++) begin
            instr_mem[instr_init_idx] = 16'h0000; // NOP
        end
    endtask

    // Task to reset the DUT and models
    task automatic do_reset;
        rst_i <= 1'b1;
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        // Initialize SFR models to known values
        sfr_wdtcon  <= 8'h00;
        sfr_status  <= 8'h00;
        sfr_fsr2l   <= 8'h00;
        sfr_fsr2h   <= 8'h00;
        sfr_bsr     <= 8'h00;
        sfr_fsr1l   <= 8'h00;
        sfr_fsr1h   <= 8'h00;
        sfr_wreg    <= 8'h00;
        sfr_fsr0l   <= 8'h00;
        sfr_fsr0h   <= 8'h00;
        sfr_prodl   <= 8'h00;
        sfr_prodh   <= 8'h00;
        sfr_prng    <= 8'h00;
        sfr_tablat  <= 8'h00;
        sfr_tblptrl <= 8'h00;
        sfr_tblptrh <= 8'h00;
        sfr_tblptru <= 8'h00;
        sfr_pcl     <= 8'h00;
        sfr_pclath  <= 8'h00;
        sfr_pclatu  <= 8'h00;
        sfr_stkptr  <= 8'h00;
        sfr_tosu    <= 8'h00;
        sfr_tosh    <= 8'h00;
        sfr_tosl    <= 8'h00;
        // Expected values
        exp_wdtcon  <= 8'h00;
        exp_status  <= 8'h00;
        exp_fsr2l   <= 8'h00;
        exp_fsr2h   <= 8'h00;
        exp_bsr     <= 8'h00;
        exp_fsr1l   <= 8'h00;
        exp_fsr1h   <= 8'h00;
        exp_wreg    <= 8'h00;
        exp_fsr0l   <= 8'h00;
        exp_fsr0h   <= 8'h00;
        exp_prodl   <= 8'h00;
        exp_prodh   <= 8'h00;
        exp_prng    <= 8'h00;
        exp_tablat  <= 8'h00;
        exp_tblptrl <= 8'h00;
        exp_tblptrh <= 8'h00;
        exp_tblptru <= 8'h00;
        exp_pcl     <= 8'h00;
        exp_pclath  <= 8'h00;
        exp_pclatu  <= 8'h00;
        exp_stkptr  <= 8'h00;
        exp_tosu    <= 8'h00;
        exp_tosh    <= 8'h00;
        exp_tosl    <= 8'h00;
        // Write detection flags
        wdtcon_write_seen  <= 1'b0;
        status_write_seen  <= 1'b0;
        fsr2l_write_seen   <= 1'b0;
        fsr2h_write_seen   <= 1'b0;
        bsr_write_seen     <= 1'b0;
        fsr1l_write_seen   <= 1'b0;
        fsr1h_write_seen   <= 1'b0;
        wreg_write_seen    <= 1'b0;
        fsr0l_write_seen   <= 1'b0;
        fsr0h_write_seen   <= 1'b0;
        prodl_write_seen   <= 1'b0;
        prodh_write_seen   <= 1'b0;
        prng_write_seen    <= 1'b0;
        tablat_write_seen  <= 1'b0;
        tblptrl_write_seen <= 1'b0;
        tblptrh_write_seen <= 1'b0;
        tblptru_write_seen <= 1'b0;
        pcl_write_seen     <= 1'b0;
        pclath_write_seen  <= 1'b0;
        pclatu_write_seen  <= 1'b0;
        stkptr_write_seen  <= 1'b0;
        tosu_write_seen    <= 1'b0;
        tosh_write_seen    <= 1'b0;
        tosl_write_seen    <= 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Task to handle instruction fetch protocol
    task automatic handle_instr_fetch;
        if (iwb_stb_o) begin
            iwb_dat_i <= instr_mem[iwb_adr_o[7:0]];
            iwb_ack_i <= 1'b1;
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
        end
    endtask

    // Task to handle data bus read (SFR read)
    task automatic handle_dwb_read;
        if (dwb_stb_o && !dwb_we_o) begin
            case (dwb_adr_o)
                aWDTCON[DSIZ-1:0]:  dwb_dat_i <= sfr_wdtcon;
                aSTATUS[DSIZ-1:0]:  dwb_dat_i <= sfr_status;
                aFSR2L[DSIZ-1:0]:   dwb_dat_i <= sfr_fsr2l;
                aFSR2H[DSIZ-1:0]:   dwb_dat_i <= sfr_fsr2h;
                aBSR[DSIZ-1:0]:     dwb_dat_i <= sfr_bsr;
                aFSR1L[DSIZ-1:0]:   dwb_dat_i <= sfr_fsr1l;
                aFSR1H[DSIZ-1:0]:   dwb_dat_i <= sfr_fsr1h;
                aWREG[DSIZ-1:0]:    dwb_dat_i <= sfr_wreg;
                aFSR0L[DSIZ-1:0]:   dwb_dat_i <= sfr_fsr0l;
                aFSR0H[DSIZ-1:0]:   dwb_dat_i <= sfr_fsr0h;
                aPRODL[DSIZ-1:0]:   dwb_dat_i <= sfr_prodl;
                aPRODH[DSIZ-1:0]:   dwb_dat_i <= sfr_prodh;
                aPRNG[DSIZ-1:0]:    dwb_dat_i <= sfr_prng;
                aTABLAT[DSIZ-1:0]:  dwb_dat_i <= sfr_tablat;
                aTBLPTRL[DSIZ-1:0]: dwb_dat_i <= sfr_tblptrl;
                aTBLPTRH[DSIZ-1:0]: dwb_dat_i <= sfr_tblptrh;
                aTBLPTRU[DSIZ-1:0]: dwb_dat_i <= sfr_tblptru;
                aPCL[DSIZ-1:0]:     dwb_dat_i <= sfr_pcl;
                aPCLATH[DSIZ-1:0]:  dwb_dat_i <= sfr_pclath;
                aPCLATU[DSIZ-1:0]:  dwb_dat_i <= sfr_pclatu;
                aSTKPTR[DSIZ-1:0]:  dwb_dat_i <= sfr_stkptr;
                aTOSU[DSIZ-1:0]:    dwb_dat_i <= sfr_tosu;
                aTOSH[DSIZ-1:0]:    dwb_dat_i <= sfr_tosh;
                aTOSL[DSIZ-1:0]:    dwb_dat_i <= sfr_tosl;
                default:            dwb_dat_i <= 8'h00;
            endcase
            dwb_ack_i <= 1'b1;
            @(posedge clk_i);
            dwb_ack_i <= 1'b0;
        end
    endtask

    // Task to handle data bus write (SFR write)
    task automatic handle_dwb_write;
        if (dwb_stb_o && dwb_we_o) begin
            case (dwb_adr_o)
                aWDTCON[DSIZ-1:0]:  begin sfr_wdtcon <= dwb_dat_o; wdtcon_write_seen <= 1'b1; end
                aSTATUS[DSIZ-1:0]:  begin sfr_status <= dwb_dat_o; status_write_seen <= 1'b1; end
                aFSR2L[DSIZ-1:0]:   begin sfr_fsr2l <= dwb_dat_o; fsr2l_write_seen <= 1'b1; end
                aFSR2H[DSIZ-1:0]:   begin sfr_fsr2h <= dwb_dat_o; fsr2h_write_seen <= 1'b1; end
                aBSR[DSIZ-1:0]:     begin sfr_bsr <= dwb_dat_o; bsr_write_seen <= 1'b1; end
                aFSR1L[DSIZ-1:0]:   begin sfr_fsr1l <= dwb_dat_o; fsr1l_write_seen <= 1'b1; end
                aFSR1H[DSIZ-1:0]:   begin sfr_fsr1h <= dwb_dat_o; fsr1h_write_seen <= 1'b1; end
                aWREG[DSIZ-1:0]:    begin sfr_wreg <= dwb_dat_o; wreg_write_seen <= 1'b1; end
                aFSR0L[DSIZ-1:0]:   begin sfr_fsr0l <= dwb_dat_o; fsr0l_write_seen <= 1'b1; end
                aFSR0H[DSIZ-1:0]:   begin sfr_fsr0h <= dwb_dat_o; fsr0h_write_seen <= 1'b1; end
                aPRODL[DSIZ-1:0]:   begin sfr_prodl <= dwb_dat_o; prodl_write_seen <= 1'b1; end
                aPRODH[DSIZ-1:0]:   begin sfr_prodh <= dwb_dat_o; prodh_write_seen <= 1'b1; end
                aPRNG[DSIZ-1:0]:    begin sfr_prng <= dwb_dat_o; prng_write_seen <= 1'b1; end
                aTABLAT[DSIZ-1:0]:  begin sfr_tablat <= dwb_dat_o; tablat_write_seen <= 1'b1; end
                aTBLPTRL[DSIZ-1:0]: begin sfr_tblptrl <= dwb_dat_o; tblptrl_write_seen <= 1'b1; end
                aTBLPTRH[DSIZ-1:0]: begin sfr_tblptrh <= dwb_dat_o; tblptrh_write_seen <= 1'b1; end
                aTBLPTRU[DSIZ-1:0]: begin sfr_tblptru <= dwb_dat_o; tblptru_write_seen <= 1'b1; end
                aPCL[DSIZ-1:0]:     begin sfr_pcl <= dwb_dat_o; pcl_write_seen <= 1'b1; end
                aPCLATH[DSIZ-1:0]:  begin sfr_pclath <= dwb_dat_o; pclath_write_seen <= 1'b1; end
                aPCLATU[DSIZ-1:0]:  begin sfr_pclatu <= dwb_dat_o; pclatu_write_seen <= 1'b1; end
                aSTKPTR[DSIZ-1:0]:  begin sfr_stkptr <= dwb_dat_o; stkptr_write_seen <= 1'b1; end
                aTOSU[DSIZ-1:0]:    begin sfr_tosu <= dwb_dat_o; tosu_write_seen <= 1'b1; end
                aTOSH[DSIZ-1:0]:    begin sfr_tosh <= dwb_dat_o; tosh_write_seen <= 1'b1; end
                aTOSL[DSIZ-1:0]:    begin sfr_tosl <= dwb_dat_o; tosl_write_seen <= 1'b1; end
            endcase
            dwb_ack_i <= 1'b1;
            @(posedge clk_i);
            dwb_ack_i <= 1'b0;
        end
    endtask

    // Task to run the core for N cycles, handling bus transactions
    task automatic run_cycles(input int cycles);
        int cyc;
        for (cyc = 0; cyc < cycles; cyc++) begin
            @(posedge clk_i);
            handle_instr_fetch();
            handle_dwb_read();
            handle_dwb_write();
        end
    endtask

    // Task to update expected SFR value after write
    task automatic update_exp_sfr(input [15:0] addr, input [7:0] val);
        case (addr)
            aWDTCON:  exp_wdtcon = val;
            aSTATUS:  exp_status = val;
            aFSR2L:   exp_fsr2l = val;
            aFSR2H:   exp_fsr2h = val;
            aBSR:     exp_bsr = val;
            aFSR1L:   exp_fsr1l = val;
            aFSR1H:   exp_fsr1h = val;
            aWREG:    exp_wreg = val;
            aFSR0L:   exp_fsr0l = val;
            aFSR0H:   exp_fsr0h = val;
            aPRODL:   exp_prodl = val;
            aPRODH:   exp_prodh = val;
            aPRNG:    exp_prng = val;
            aTABLAT:  exp_tablat = val;
            aTBLPTRL: exp_tblptrl = val;
            aTBLPTRH: exp_tblptrh = val;
            aTBLPTRU: exp_tblptru = val;
            aPCL:     exp_pcl = val;
            aPCLATH:  exp_pclath = val;
            aPCLATU:  exp_pclatu = val;
            aSTKPTR:  exp_stkptr = val;
            aTOSU:    exp_tosu = val;
            aTOSH:    exp_tosh = val;
            aTOSL:    exp_tosl = val;
        endcase
    endtask

    // Task to write a value to an SFR by executing instructions
    task automatic write_sfr(input [15:0] sfr_addr, input [7:0] value);
        // Program: MOVLW value, MOVWF sfr_addr_low, NOP
        instr_mem[0] = encode_movlw(value);
        instr_mem[1] = encode_movwf(sfr_addr[7:0]);
        instr_mem[2] = 16'h0000; // NOP
        // Run enough cycles to execute these instructions
        run_cycles(30);
        // Update expected value
        update_exp_sfr(sfr_addr, value);
    endtask

    // Task to check all SFR values against expected
    task automatic check_all_sfrs;
        if (sfr_wdtcon !== exp_wdtcon)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WDTCON mismatch: got %h, expected %h", sfr_wdtcon, exp_wdtcon);
        if (sfr_status !== exp_status)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STATUS mismatch: got %h, expected %h", sfr_status, exp_status);
        if (sfr_fsr2l !== exp_fsr2l)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2L mismatch: got %h, expected %h", sfr_fsr2l, exp_fsr2l);
        if (sfr_fsr2h !== exp_fsr2h)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR2H mismatch: got %h, expected %h", sfr_fsr2h, exp_fsr2h);
        if (sfr_bsr !== exp_bsr)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] BSR mismatch: got %h, expected %h", sfr_bsr, exp_bsr);
        if (sfr_fsr1l !== exp_fsr1l)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1L mismatch: got %h, expected %h", sfr_fsr1l, exp_fsr1l);
        if (sfr_fsr1h !== exp_fsr1h)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR1H mismatch: got %h, expected %h", sfr_fsr1h, exp_fsr1h);
        if (sfr_wreg !== exp_wreg)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] WREG mismatch: got %h, expected %h", sfr_wreg, exp_wreg);
        if (sfr_fsr0l !== exp_fsr0l)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0L mismatch: got %h, expected %h", sfr_fsr0l, exp_fsr0l);
        if (sfr_fsr0h !== exp_fsr0h)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] FSR0H mismatch: got %h, expected %h", sfr_fsr0h, exp_fsr0h);
        if (sfr_prodl !== exp_prodl)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODL mismatch: got %h, expected %h", sfr_prodl, exp_prodl);
        if (sfr_prodh !== exp_prodh)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRODH mismatch: got %h, expected %h", sfr_prodh, exp_prodh);
        if (sfr_prng !== exp_prng)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PRNG mismatch: got %h, expected %h", sfr_prng, exp_prng);
        if (sfr_tablat !== exp_tablat)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TABLAT mismatch: got %h, expected %h", sfr_tablat, exp_tablat);
        if (sfr_tblptrl !== exp_tblptrl)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRL mismatch: got %h, expected %h", sfr_tblptrl, exp_tblptrl);
        if (sfr_tblptrh !== exp_tblptrh)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRH mismatch: got %h, expected %h", sfr_tblptrh, exp_tblptrh);
        if (sfr_tblptru !== exp_tblptru)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TBLPTRU mismatch: got %h, expected %h", sfr_tblptru, exp_tblptru);
        if (sfr_pcl !== exp_pcl)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCL mismatch: got %h, expected %h", sfr_pcl, exp_pcl);
        if (sfr_pclath !== exp_pclath)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATH mismatch: got %h, expected %h", sfr_pclath, exp_pclath);
        if (sfr_pclatu !== exp_pclatu)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] PCLATU mismatch: got %h, expected %h", sfr_pclatu, exp_pclatu);
        if (sfr_stkptr !== exp_stkptr)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] STKPTR mismatch: got %h, expected %h", sfr_stkptr, exp_stkptr);
        if (sfr_tosu !== exp_tosu)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSU mismatch: got %h, expected %h", sfr_tosu, exp_tosu);
        if (sfr_tosh !== exp_tosh)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSH mismatch: got %h, expected %h", sfr_tosh, exp_tosh);
        if (sfr_tosl !== exp_tosl)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] TOSL mismatch: got %h, expected %h", sfr_tosl, exp_tosl);
    endtask

    // Test scenarios
    task automatic test_read_wdtcon;
        write_sfr(aWDTCON, 8'hA5);
        if (!wdtcon_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_wdtcon: no write transaction observed");
        if (sfr_wdtcon !== 8'hA5)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_wdtcon failed");
    endtask

    task automatic test_read_status;
        write_sfr(aSTATUS, 8'h3C);
        if (!status_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_status: no write transaction observed");
        if (sfr_status !== 8'h3C)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_status failed");
    endtask

    task automatic test_read_fsr2l;
        write_sfr(aFSR2L, 8'h5A);
        if (!fsr2l_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2l: no write transaction observed");
        if (sfr_fsr2l !== 8'h5A)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2l failed");
    endtask

    task automatic test_read_fsr2h;
        write_sfr(aFSR2H, 8'h0F);
        if (!fsr2h_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2h: no write transaction observed");
        if (sfr_fsr2h !== 8'h0F)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr2h failed");
    endtask

    task automatic test_read_bsr;
        write_sfr(aBSR, 8'h0F);
        if (!bsr_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_bsr: no write transaction observed");
        if (sfr_bsr !== 8'h0F)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_bsr failed");
    endtask

    task automatic test_read_fsr1l;
        write_sfr(aFSR1L, 8'h78);
        if (!fsr1l_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1l: no write transaction observed");
        if (sfr_fsr1l !== 8'h78)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1l failed");
    endtask

    task automatic test_read_fsr1h;
        write_sfr(aFSR1H, 8'h01);
        if (!fsr1h_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1h: no write transaction observed");
        if (sfr_fsr1h !== 8'h01)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr1h failed");
    endtask

    task automatic test_read_wreg;
        write_sfr(aWREG, 8'h42);
        if (!wreg_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_wreg: no write transaction observed");
        if (sfr_wreg !== 8'h42)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_wreg failed");
    endtask

    task automatic test_read_fsr0l;
        write_sfr(aFSR0L, 8'hCD);
        if (!fsr0l_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0l: no write transaction observed");
        if (sfr_fsr0l !== 8'hCD)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0l failed");
    endtask

    task automatic test_read_fsr0h;
        write_sfr(aFSR0H, 8'h02);
        if (!fsr0h_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0h: no write transaction observed");
        if (sfr_fsr0h !== 8'h02)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_fsr0h failed");
    endtask

    task automatic test_read_prodl;
        write_sfr(aPRODL, 8'h33);
        if (!prodl_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodl: no write transaction observed");
        if (sfr_prodl !== 8'h33)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodl failed");
    endtask

    task automatic test_read_prodh;
        write_sfr(aPRODH, 8'h44);
        if (!prodh_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodh: no write transaction observed");
        if (sfr_prodh !== 8'h44)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_prodh failed");
    endtask

    task automatic test_read_prng;
        write_sfr(aPRNG, 8'h55);
        if (!prng_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_prng: no write transaction observed");
        if (sfr_prng !== 8'h55)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_prng failed");
    endtask

    task automatic test_read_tablat;
        write_sfr(aTABLAT, 8'h66);
        if (!tablat_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tablat: no write transaction observed");
        if (sfr_tablat !== 8'h66)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tablat failed");
    endtask

    task automatic test_read_tblptrl;
        write_sfr(aTBLPTRL, 8'h77);
        if (!tblptrl_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrl: no write transaction observed");
        if (sfr_tblptrl !== 8'h77)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrl failed");
    endtask

    task automatic test_read_tblptrh;
        write_sfr(aTBLPTRH, 8'h88);
        if (!tblptrh_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrh: no write transaction observed");
        if (sfr_tblptrh !== 8'h88)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptrh failed");
    endtask

    task automatic test_read_tblptru;
        write_sfr(aTBLPTRU, 8'h99);
        if (!tblptru_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptru: no write transaction observed");
        if (sfr_tblptru !== 8'h99)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tblptru failed");
    endtask

    task automatic test_read_pcl;
        write_sfr(aPCL, 8'hAA);
        if (!pcl_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_pcl: no write transaction observed");
        if (sfr_pcl !== 8'hAA)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_pcl failed");
    endtask

    task automatic test_read_pclath;
        write_sfr(aPCLATH, 8'hBB);
        if (!pclath_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclath: no write transaction observed");
        if (sfr_pclath !== 8'hBB)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclath failed");
    endtask

    task automatic test_read_pclatu;
        write_sfr(aPCLATU, 8'hCC);
        if (!pclatu_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclatu: no write transaction observed");
        if (sfr_pclatu !== 8'hCC)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_pclatu failed");
    endtask

    task automatic test_read_stkptr;
        write_sfr(aSTKPTR, 8'hDD);
        if (!stkptr_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_stkptr: no write transaction observed");
        if (sfr_stkptr !== 8'hDD)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_stkptr failed");
    endtask

    task automatic test_read_tosu;
        write_sfr(aTOSU, 8'hEE);
        if (!tosu_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosu: no write transaction observed");
        if (sfr_tosu !== 8'hEE)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosu failed");
    endtask

    task automatic test_read_tosh;
        write_sfr(aTOSH, 8'h11);
        if (!tosh_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosh: no write transaction observed");
        if (sfr_tosh !== 8'h11)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosh failed");
    endtask

    task automatic test_read_tosl;
        write_sfr(aTOSL, 8'h22);
        if (!tosl_write_seen)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosl: no write transaction observed");
        if (sfr_tosl !== 8'h22)
            $fatal(1, "FAIL: [REQ_SPECIAL_FUNCTION_REGISTERS] read_tosl failed");
    endtask

    task automatic test_sfr_region_read;
        // Write unique values to all SFRs
        write_sfr(aWDTCON,  8'h01);
        write_sfr(aSTATUS,  8'h02);
        write_sfr(aFSR2L,   8'h03);
        write_sfr(aFSR2H,   8'h04);
        write_sfr(aBSR,     8'h05);
        write_sfr(aFSR1L,   8'h06);
        write_sfr(aFSR1H,   8'h07);
        write_sfr(aWREG,    8'h08);
        write_sfr(aFSR0L,   8'h09);
        write_sfr(aFSR0H,   8'h0A);
        write_sfr(aPRODL,    8'h0B);
        write_sfr(aPRODH,    8'h0C);
        write_sfr(aPRNG,     8'h0D);
        write_sfr(aTABLAT,   8'h0E);
        write_sfr(aTBLPTRL,  8'h0F);
        write_sfr(aTBLPTRH,  8'h10);
        write_sfr(aTBLPTRU,  8'h11);
        write_sfr(aPCL,      8'h12);
        write_sfr(aPCLATH,   8'h13);
        write_sfr(aPCLATU,   8'h14);
        write_sfr(aSTKPTR,   8'h15);
        write_sfr(aTOSU,     8'h16);
        write_sfr(aTOSH,     8'h17);
        write_sfr(aTOSL,     8'h18);
        // Check all
        check_all_sfrs();
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        init_instr_mem();
        do_reset();

        // Run tests
        test_read_wdtcon();
        test_read_status();
        test_read_fsr2l();
        test_read_fsr2h();
        test_read_bsr();
        test_read_fsr1l();
        test_read_fsr1h();
        test_read_wreg();
        test_read_fsr0l();
        test_read_fsr0h();
        test_read_prodl();
        test_read_prodh();
        test_read_prng();
        test_read_tablat();
        test_read_tblptrl();
        test_read_tblptrh();
        test_read_tblptru();
        test_read_pcl();
        test_read_pclath();
        test_read_pclatu();
        test_read_stkptr();
        test_read_tosu();
        test_read_tosh();
        test_read_tosl();
        test_sfr_region_read();

        $display("PASS: [REQ_SPECIAL_FUNCTION_REGISTERS]");
        $finish;
    end

endmodule
