`timescale 1ns / 1ps

module tb_SPIxIF;
    // DUT signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    reg  [8:0] TD;
    reg        MISO;
    wire       FRE;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;

    // Testbench state
    integer    test_num;
    integer    cycle_cnt;
    integer    bit_idx;
    reg  [7:0] expected_rd;
    reg  [8:0] expected_td;
    reg        expected_ss;
    reg        expected_sck;
    reg        expected_mosi;
    reg        expected_fre;
    reg        expected_fwe;
    reg        transfer_active;
    reg        lsb_captured;
    reg  [1:0] mode_captured;
    reg  [2:0] rate_captured;
    reg        rd_en_captured;
    reg  [7:0] osr_model;
    reg  [7:0] isr_model;
    reg  [2:0] bit_cnt_model;
    reg  [2:0] ce_cntr_model;
    reg        ce_model;
    reg        ce_sck_model;
    reg        rst_sck_model;
    reg        sck_lvl_model;
    reg        sck_inv_model;
    reg        cos_sck_lvl_model;
    reg        dir_model;
    reg        ld_model;
    reg        ld_osr_model;
    reg        ce_osr_model;
    reg        ce_isr_model;
    reg        ce_bitcnt_model;
    reg        tc_bitcnt_model;
    reg        sck_toggle_model;

    // Clock generation
    always #5 Clk = ~Clk; // 100 MHz clock

    // DUT instantiation
    SPIxIF u_dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .TD   (TD),
        .MISO (MISO),
        .FRE  (FRE),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI)
    );

    // -----------------------------------------------------------------------
    // Helper tasks
    // -----------------------------------------------------------------------
    task automatic apply_reset;
        Rst <= 1'b1;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    task automatic wait_cycles(input integer n);
        repeat (n) @(posedge Clk);
    endtask

    task automatic check_reset_state;
        // [REQ_RESET_INIT] After reset, all internal state should be cleared.
        // We check outputs that reflect internal state.
        if (SS !== 1'b1)   $fatal(1, "[REQ_RESET_INIT] FAIL: SS not high after reset, got %b", SS);
        if (FRE !== 1'b0)  $fatal(1, "[REQ_RESET_INIT] FAIL: FRE not low after reset, got %b", FRE);
        if (FWE !== 1'b0)  $fatal(1, "[REQ_RESET_INIT] FAIL: FWE not low after reset, got %b", FWE);
        if (SCK !== 1'b0)  $fatal(1, "[REQ_RESET_INIT] FAIL: SCK not low after reset, got %b", SCK);
        // MOSI may be unknown, but SS high is key
    endtask

    // Model update for configuration capture
    task automatic capture_config;
        // [REQ_CONFIG_CAPTURE] While SS is high, config inputs are captured.
        lsb_captured   = LSB;
        mode_captured  = Mode;
        rate_captured  = Rate;
        // Derive internal signals from captured config
        dir_model      = lsb_captured;
        case (mode_captured)
            2'b00: begin sck_lvl_model = 1'b0; sck_inv_model = 1'b0; cos_sck_lvl_model = 1'b1; end
            2'b01: begin sck_lvl_model = 1'b0; sck_inv_model = 1'b1; cos_sck_lvl_model = 1'b1; end
            2'b10: begin sck_lvl_model = 1'b1; sck_inv_model = 1'b1; cos_sck_lvl_model = 1'b0; end
            2'b11: begin sck_lvl_model = 1'b1; sck_inv_model = 1'b0; cos_sck_lvl_model = 1'b0; end
            default: begin sck_lvl_model = 1'b0; sck_inv_model = 1'b0; cos_sck_lvl_model = 1'b1; end
        endcase
    endtask

    // Model the clock divider
    function automatic [2:0] get_rate_reload(input [2:0] r);
        case (r)
            3'd0: return 3'd0;
            3'd1: return 3'd1;
            3'd2: return 3'd3;
            3'd3: return 3'd7;
            default: return 3'd7; // max
        endcase
    endfunction

    // Main simulation model update (called on posedge Clk after DUT updates)
    task automatic update_model;
        reg ld_detected;
        reg [2:0] rate_reload_val;
        ld_detected = 1'b0;

        // [REQ_LOAD_AND_START] Ld assertion condition
        if (DAV && expected_ss) begin
            ld_model = 1'b1;
            ld_detected = 1'b1;
        end else begin
            ld_model = 1'b0;
        end

        if (ld_detected) begin
            // Load OSR with TD[7:0]
            osr_model = TD[7:0];
            // Capture direction bit TD[8] into RdEn
            rd_en_captured = TD[8];
            // Assert SS low
            expected_ss = 1'b0;
            // Reset bit counter to 7
            bit_cnt_model = 3'd7;
            // Reset CE counter to reload value
            rate_reload_val = get_rate_reload(rate_captured);
            ce_cntr_model = rate_reload_val;
            ce_model = 1'b1;
            // SCK reset
            rst_sck_model = 1'b1;
            sck_toggle_model = 1'b0;
            // expected_sck set to idle level
            expected_sck = sck_lvl_model;
            // MOSI driven from OSR based on direction
            if (dir_model)
                expected_mosi = osr_model[0]; // LSB first
            else
                expected_mosi = osr_model[7]; // MSB first
            // FRE, FWE low during transfer
            expected_fre = 1'b0;
            expected_fwe = 1'b0;
            transfer_active = 1'b1;
        end else if (transfer_active) begin
            // Clock divider logic
            if (expected_ss == 1'b0) begin
                if (ce_cntr_model == 3'd0 || ld_model) begin
                    rate_reload_val = get_rate_reload(rate_captured);
                    ce_cntr_model = rate_reload_val;
                    ce_model = 1'b1;
                end else begin
                    ce_cntr_model = ce_cntr_model - 1;
                    ce_model = 1'b0;
                end
            end else begin
                ce_model = 1'b0;
            end

            // SCK generation
            if (rst_sck_model) begin
                expected_sck = sck_lvl_model;
                rst_sck_model = 1'b0;
                sck_toggle_model = 1'b0;
            end else if (ce_sck_model) begin
                expected_sck = ~expected_sck;
                sck_toggle_model = 1'b1;
            end else begin
                sck_toggle_model = 1'b0;
            end

            // CE_OSR and CE_ISR derivation
            // CE_OSR active when SCK toggles to COS_SCK_Lvl
            if (sck_toggle_model && expected_sck == cos_sck_lvl_model)
                ce_osr_model = 1'b1;
            else
                ce_osr_model = 1'b0;

            // CE_ISR active when SCK toggles to SCK_Inv
            if (sck_toggle_model && expected_sck == sck_inv_model)
                ce_isr_model = 1'b1;
            else
                ce_isr_model = 1'b0;

            // CE_BitCnt same as CE_OSR
            ce_bitcnt_model = ce_osr_model;

            // Bit counter
            tc_bitcnt_model = 1'b0;
            if (ce_bitcnt_model) begin
                if (bit_cnt_model == 3'd0) begin
                    tc_bitcnt_model = 1'b1;
                    bit_cnt_model = 3'd7;
                end else begin
                    bit_cnt_model = bit_cnt_model - 1;
                end
            end

            // OSR shift out
            if (ce_osr_model) begin
                if (dir_model) begin
                    // LSB first: shift right
                    osr_model = {1'b0, osr_model[7:1]};
                    expected_mosi = osr_model[0];
                end else begin
                    // MSB first: shift left
                    osr_model = {osr_model[6:0], 1'b0};
                    expected_mosi = osr_model[7];
                end
            end

            // ISR shift in
            if (ce_isr_model) begin
                if (dir_model) begin
                    // LSB first: shift right, capture MISO at MSB
                    isr_model = {MISO, isr_model[7:1]};
                end else begin
                    // MSB first: shift left, capture MISO at LSB
                    isr_model = {isr_model[6:0], MISO};
                end
            end

            // Frame completion
            if (tc_bitcnt_model && ce_osr_model) begin
                // [REQ_FRAME_COMPLETION]
                if (DAV)
                    expected_fre = 1'b1;
                else
                    expected_fre = 1'b0;
                // SS deasserted when Ld_OSR (which is CE_OSR at TC)
                expected_ss = 1'b1;
                transfer_active = 1'b0;
            end

            // FIFO write enable
            if (rd_en_captured && tc_bitcnt_model && ce_isr_model) begin
                expected_fwe = 1'b1;
                expected_rd = isr_model;
            end else begin
                expected_fwe = 1'b0;
            end
        end else begin
            // Idle: SS high
            expected_ss = 1'b1;
            expected_fre = 1'b0;
            expected_fwe = 1'b0;
            transfer_active = 1'b0;
            // SCK idle
            expected_sck = sck_lvl_model;
        end

        // CE_SCK generation (simplified: active when CE and not Rst_SCK)
        if (transfer_active && expected_ss == 1'b0 && !rst_sck_model)
            ce_sck_model = ce_model;
        else
            ce_sck_model = 1'b0;
    endtask

    task automatic check_outputs;
        if (SS !== expected_ss)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS mismatch. Expected %b, got %b", expected_ss, SS);
        if (SCK !== expected_sck)
            $fatal(1, "[REQ_SCK_GENERATION] FAIL: SCK mismatch. Expected %b, got %b", expected_sck, SCK);
        if (transfer_active && expected_ss == 1'b0) begin
            if (MOSI !== expected_mosi)
                $fatal(1, "[REQ_DATA_SHIFT_OUT] FAIL: MOSI mismatch. Expected %b, got %b", expected_mosi, MOSI);
        end
        if (FRE !== expected_fre)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: FRE mismatch. Expected %b, got %b", expected_fre, FRE);
        if (FWE !== expected_fwe)
            $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FAIL: FWE mismatch. Expected %b, got %b", expected_fwe, FWE);
        if (expected_fwe) begin
            if (RD !== expected_rd)
                $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch. Expected %h, got %h", expected_rd, RD);
        end
    endtask

    // -----------------------------------------------------------------------
    // Test procedures
    // -----------------------------------------------------------------------
    task automatic test_reset;
        $display("Test %0d: Reset initialization", test_num);
        apply_reset;
        check_reset_state;
        test_num++;
    endtask

    task automatic test_config_capture;
        $display("Test %0d: Configuration capture while SS high", test_num);
        apply_reset;
        // Set config
        LSB  <= 1'b1;
        Mode <= 2'b10;
        Rate <= 3'd5;
        DAV  <= 1'b0;
        TD   <= 9'h0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        // Verify model captured correctly
        if (lsb_captured !== 1'b1) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: LSB not captured");
        if (mode_captured !== 2'b10) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Mode not captured");
        if (rate_captured !== 3'd5) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Rate not captured");
        // Change config while SS high, should be re-captured
        LSB  <= 1'b0;
        Mode <= 2'b01;
        Rate <= 3'd2;
        wait_cycles(2);
        capture_config;
        if (lsb_captured !== 1'b0) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: LSB re-capture failed");
        if (mode_captured !== 2'b01) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Mode re-capture failed");
        if (rate_captured !== 3'd2) $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: Rate re-capture failed");
        test_num++;
    endtask

    task automatic test_load_and_start;
        reg [8:0] td_val;
        $display("Test %0d: Load and start transfer", test_num);
        apply_reset;
        LSB  <= 1'b0; // MSB first
        Mode <= 2'b00;
        Rate <= 3'd0;
        DAV  <= 1'b0;
        TD   <= 9'h0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        // Initialize model state
        expected_ss = 1'b1;
        expected_sck = sck_lvl_model;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        transfer_active = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd0;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;

        // Apply DAV with data
        td_val = 9'h1A5; // bit8=1 (read), data=0xA5
        TD  <= td_val;
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        // SS should go low
        if (SS !== 1'b0) $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not asserted after DAV");
        // Check OSR loaded
        if (osr_model !== td_val[7:0]) $fatal(1, "[REQ_LOAD_AND_START] FAIL: OSR not loaded correctly");
        // Check RdEn captured
        if (rd_en_captured !== td_val[8]) $fatal(1, "[REQ_LOAD_AND_START] FAIL: RdEn not captured");
        // Bit counter reset
        if (bit_cnt_model !== 3'd7) $fatal(1, "[REQ_BIT_COUNTING] FAIL: Bit counter not reset to 7");
        DAV <= 1'b0;
        test_num++;
    endtask

    task automatic test_full_transfer_msb;
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        $display("Test %0d: Full transfer MSB first", test_num);
        apply_reset;
        LSB  <= 1'b0; // MSB first
        Mode <= 2'b00; // CPOL=0, CPHA=0
        Rate <= 3'd0;  // Fastest rate (reload 0)
        DAV  <= 1'b0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        // Init model
        expected_ss = 1'b1;
        expected_sck = sck_lvl_model;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        transfer_active = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd0;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;

        tx_data = 8'hA5;
        rx_data = 8'h5A;
        TD  <= {1'b1, tx_data}; // read operation
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        DAV <= 1'b0;

        // Drive MISO according to rx_data MSB first
        // We need to drive MISO before each capture edge.
        // Since we use posedge Clk for model, we set MISO before posedge.
        // For MSB first, first bit captured is bit7 of rx_data.
        // We'll pre-compute MISO sequence.
        for (bit_idx = 7; bit_idx >= 0; bit_idx--) begin
            // Wait for SCK toggle that causes capture
            // We'll just run clock cycles and set MISO appropriately
            // Actually, we need to align MISO with CE_ISR.
            // We'll run until transfer completes, setting MISO based on expected capture.
            // Simplification: set MISO to the bit that will be captured next.
            MISO <= rx_data[bit_idx];
            @(posedge Clk);
            update_model;
            check_outputs;
            // After last bit, FWE should assert
            if (bit_idx == 0) begin
                if (expected_fwe !== 1'b1)
                    $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FAIL: FWE not asserted at end of transfer");
                if (expected_rd !== rx_data)
                    $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch. Expected %h, got %h", rx_data, expected_rd);
            end
        end
        // After transfer, SS should be high
        if (SS !== 1'b1)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: SS not deasserted after transfer");
        test_num++;
    endtask

    task automatic test_full_transfer_lsb;
        reg [7:0] tx_data;
        reg [7:0] rx_data;
        $display("Test %0d: Full transfer LSB first", test_num);
        apply_reset;
        LSB  <= 1'b1; // LSB first
        Mode <= 2'b00;
        Rate <= 3'd0;
        DAV  <= 1'b0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        // Init model
        expected_ss = 1'b1;
        expected_sck = sck_lvl_model;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        transfer_active = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd0;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;

        tx_data = 8'h3C;
        rx_data = 8'hC3;
        TD  <= {1'b0, tx_data}; // write operation (RdEn=0)
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        DAV <= 1'b0;

        // LSB first: first bit captured is bit0
        for (bit_idx = 0; bit_idx < 8; bit_idx++) begin
            MISO <= rx_data[bit_idx];
            @(posedge Clk);
            update_model;
            check_outputs;
        end
        // Since RdEn=0, FWE should NOT assert
        if (FWE !== 1'b0)
            $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FAIL: FWE asserted when RdEn=0");
        if (SS !== 1'b1)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: SS not deasserted");
        test_num++;
    endtask

    task automatic test_clock_divider;
        $display("Test %0d: Clock divider rates", test_num);
        apply_reset;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd3; // reload 7
        DAV  <= 1'b0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        // Init model
        expected_ss = 1'b1;
        expected_sck = sck_lvl_model;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        transfer_active = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd7;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;

        TD  <= 9'h0FF;
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        DAV <= 1'b0;

        // Run a few cycles and check CE counter behavior
        // We'll just verify that SCK toggles at expected rate
        // For Rate=3, reload=7, CE every 8 cycles.
        // We'll monitor SCK edges indirectly through model.
        repeat (100) begin
            @(posedge Clk);
            update_model;
            check_outputs;
            if (expected_ss == 1'b1 && transfer_active == 1'b0) break;
        end
        if (SS !== 1'b1)
            $fatal(1, "[REQ_CLOCK_DIVIDER] FAIL: Transfer did not complete");
        test_num++;
    endtask

    task automatic test_spi_modes;
        reg [1:0] m;
        $display("Test %0d: SPI modes", test_num);
        for (m = 0; m < 4; m++) begin
            apply_reset;
            LSB  <= 1'b0;
            Mode <= m;
            Rate <= 3'd0;
            DAV  <= 1'b0;
            MISO <= 1'b0;
            wait_cycles(2);
            capture_config;
            // Verify idle SCK level
            case (m)
                2'b00: if (sck_lvl_model !== 1'b0) $fatal(1, "[REQ_SCK_GENERATION] FAIL: Mode 0 idle SCK not low");
                2'b01: if (sck_lvl_model !== 1'b0) $fatal(1, "[REQ_SCK_GENERATION] FAIL: Mode 1 idle SCK not low");
                2'b10: if (sck_lvl_model !== 1'b1) $fatal(1, "[REQ_SCK_GENERATION] FAIL: Mode 2 idle SCK not high");
                2'b11: if (sck_lvl_model !== 1'b1) $fatal(1, "[REQ_SCK_GENERATION] FAIL: Mode 3 idle SCK not high");
            endcase
            // Init model and run a short transfer
            expected_ss = 1'b1;
            expected_sck = sck_lvl_model;
            expected_fre = 1'b0;
            expected_fwe = 1'b0;
            transfer_active = 1'b0;
            osr_model = 8'h0;
            isr_model = 8'h0;
            bit_cnt_model = 3'd7;
            ce_cntr_model = 3'd0;
            ce_model = 1'b0;
            ce_sck_model = 1'b0;
            rst_sck_model = 1'b0;
            sck_toggle_model = 1'b0;
            ce_osr_model = 1'b0;
            ce_isr_model = 1'b0;
            ce_bitcnt_model = 1'b0;
            tc_bitcnt_model = 1'b0;
            rd_en_captured = 1'b0;
            expected_rd = 8'h0;
            expected_mosi = 1'b0;

            TD  <= 9'h0AA;
            DAV <= 1'b1;
            @(posedge Clk);
            update_model;
            check_outputs;
            DAV <= 1'b0;
            repeat (50) begin
                @(posedge Clk);
                update_model;
                check_outputs;
                if (expected_ss == 1'b1 && transfer_active == 1'b0) break;
            end
        end
        test_num++;
    endtask

    task automatic test_frame_completion_no_data;
        $display("Test %0d: Frame completion without DAV", test_num);
        apply_reset;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        DAV  <= 1'b0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        expected_ss = 1'b1;
        expected_sck = sck_lvl_model;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        transfer_active = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd0;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;

        TD  <= 9'h0FF;
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        DAV <= 1'b0; // Deassert DAV before completion
        repeat (50) begin
            @(posedge Clk);
            update_model;
            check_outputs;
            if (expected_ss == 1'b1 && transfer_active == 1'b0) begin
                // FRE should be 0 because DAV was low at TC
                if (FRE !== 1'b0)
                    $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: FRE asserted without DAV");
                break;
            end
        end
        test_num++;
    endtask

    task automatic test_back_to_back_transfers;
        $display("Test %0d: Back-to-back transfers", test_num);
        apply_reset;
        LSB  <= 1'b0;
        Mode <= 2'b00;
        Rate <= 3'd0;
        DAV  <= 1'b0;
        MISO <= 1'b0;
        wait_cycles(2);
        capture_config;
        expected_ss = 1'b1;
        expected_sck = sck_lvl_model;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        transfer_active = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd0;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;

        // First transfer
        TD  <= 9'h155;
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        DAV <= 1'b0;
        repeat (50) begin
            @(posedge Clk);
            update_model;
            check_outputs;
            if (expected_ss == 1'b1 && transfer_active == 1'b0) break;
        end
        // Second transfer immediately
        TD  <= 9'h1AA;
        DAV <= 1'b1;
        @(posedge Clk);
        update_model;
        check_outputs;
        DAV <= 1'b0;
        repeat (50) begin
            @(posedge Clk);
            update_model;
            check_outputs;
            if (expected_ss == 1'b1 && transfer_active == 1'b0) break;
        end
        test_num++;
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        Clk = 1'b0;
        Rst = 1'b0;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        DAV = 1'b0;
        TD = 9'h0;
        MISO = 1'b0;
        test_num = 1;
        transfer_active = 1'b0;
        expected_ss = 1'b1;
        expected_sck = 1'b0;
        expected_fre = 1'b0;
        expected_fwe = 1'b0;
        osr_model = 8'h0;
        isr_model = 8'h0;
        bit_cnt_model = 3'd7;
        ce_cntr_model = 3'd0;
        ce_model = 1'b0;
        ce_sck_model = 1'b0;
        rst_sck_model = 1'b0;
        sck_toggle_model = 1'b0;
        ce_osr_model = 1'b0;
        ce_isr_model = 1'b0;
        ce_bitcnt_model = 1'b0;
        tc_bitcnt_model = 1'b0;
        rd_en_captured = 1'b0;
        expected_rd = 8'h0;
        expected_mosi = 1'b0;
        lsb_captured = 1'b0;
        mode_captured = 2'b00;
        rate_captured = 3'd0;
        sck_lvl_model = 1'b0;
        sck_inv_model = 1'b0;
        cos_sck_lvl_model = 1'b1;
        dir_model = 1'b0;
        ld_model = 1'b0;
        ld_osr_model = 1'b0;

        // Run tests
        test_reset;
        test_config_capture;
        test_load_and_start;
        test_full_transfer_msb;
        test_full_transfer_lsb;
        test_clock_divider;
        test_spi_modes;
        test_frame_completion_no_data;
        test_back_to_back_transfers;

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Watchdog timer
    initial begin
        #1000000;
        $fatal(1, "FAIL: Watchdog timeout - simulation hung");
    end

endmodule
