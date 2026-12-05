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
    integer    bit_idx;
    reg  [7:0] expected_RD;
    reg  [8:0] expected_TD;
    reg        expected_SS;
    reg        expected_SCK;
    reg        expected_MOSI;
    reg        expected_FRE;
    reg        expected_FWE;
    reg        expected_dir;
    reg  [1:0] expected_mode;
    reg  [2:0] expected_rate;
    reg        transfer_active;
    reg  [3:0] bit_count;
    reg  [7:0] shift_reg_out;
    reg  [7:0] shift_reg_in;
    reg        rd_en;
    reg  [7:0] ce_counter;
    reg        ld;
    reg        tc_bitcnt;
    reg        sck_level;
    reg        sck_inv_level;
    reg        cos_sck_level;
    reg  [7:0] rRate_val;
    reg        fwe_pulsed;
    reg        fre_pulsed;

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock

    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .TD(TD),
        .MISO(MISO),
        .FRE(FRE),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI)
    );

    // Helper functions
    function automatic [7:0] get_rRate(input [2:0] rate);
        case (rate)
            3'd0: get_rRate = 8'd1;
            3'd1: get_rRate = 8'd2;
            3'd2: get_rRate = 8'd4;
            3'd3: get_rRate = 8'd8;
            3'd4: get_rRate = 8'd16;
            3'd5: get_rRate = 8'd32;
            3'd6: get_rRate = 8'd64;
            3'd7: get_rRate = 8'd128;
            default: get_rRate = 8'd1;
        endcase
    endfunction

    function automatic [1:0] get_sck_config(input [1:0] mode);
        case (mode)
            2'd0: get_sck_config = 2'b00;  // CPOL=0, CPHA=0
            2'd1: get_sck_config = 2'b00;  // CPOL=0, CPHA=1
            2'd2: get_sck_config = 2'b10;  // CPOL=1, CPHA=0
            2'd3: get_sck_config = 2'b10;  // CPOL=1, CPHA=1
            default: get_sck_config = 2'b00;
        endcase
    endfunction

    // Task to apply reset and wait for stabilization
    task automatic apply_reset();
        Rst = 1'b1;
        repeat (8) @(posedge Clk);
        Rst = 1'b0;
        repeat (8) @(posedge Clk);
    endtask

    // Task to configure DUT
    // Drives inputs on negedge to avoid races with DUT sampling on posedge
    task automatic configure_dut(input lsb, input [1:0] mode, input [2:0] rate);
        @(negedge Clk);
        LSB  = lsb;
        Mode = mode;
        Rate = rate;
        expected_dir   = lsb;
        expected_mode  = mode;
        expected_rate  = rate;
        rRate_val      = get_rRate(rate);
        // For Mode 0 and Mode 1: CPOL=0, SCK idle = 0
        // For Mode 2 and Mode 3: CPOL=1, SCK idle = 1
        case (mode)
            2'd0: begin sck_level = 1'b0; sck_inv_level = 1'b0; end
            2'd1: begin sck_level = 1'b0; sck_inv_level = 1'b1; end
            2'd2: begin sck_level = 1'b1; sck_inv_level = 1'b0; end
            2'd3: begin sck_level = 1'b1; sck_inv_level = 1'b1; end
            default: begin sck_level = 1'b0; sck_inv_level = 1'b0; end
        endcase
        cos_sck_level = sck_level ^ sck_inv_level;
        // Wait for DUT to register and propagate configuration
        repeat (5) @(posedge Clk);
    endtask

    // Task to start a transfer
    task automatic start_transfer(input [8:0] td, input miso_init);
        // Wait for SS to be high (idle)
        while (SS !== 1'b1) begin
            @(posedge Clk);
        end

        // Drive on negedge to avoid races
        @(negedge Clk);
        DAV = 1'b1;
        TD  = td;
        MISO = miso_init;
        expected_TD = td;
        rd_en = td[8];
        transfer_active = 1'b1;
        bit_count = 4'd7;
        expected_SS = 1'b0;
        expected_FRE = 1'b0;
        expected_FWE = 1'b0;
        fwe_pulsed = 1'b0;
        fre_pulsed = 1'b0;

        shift_reg_out = td[7:0];
        if (expected_dir) begin
            expected_MOSI = shift_reg_out[0];
        end else begin
            expected_MOSI = shift_reg_out[7];
        end

        // Initialize expected_SCK to idle level
        expected_SCK = sck_level;

        // Wait for Ld to be asserted (SS goes low)
        @(posedge Clk);
        if (SS !== 1'b0)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not asserted after DAV");

        DAV = 1'b0;
        ld = 1'b1;
        ce_counter = rRate_val;
    endtask

    // Task to run one clock cycle during transfer
    task automatic run_spi_cycle();
        reg [7:0] ce_cntr_next;
        reg       ce_expected;
        reg       sck_next;
        reg       ce_osr_expected;
        reg       ce_isr_expected;
        reg       ce_bitcnt_expected;
        reg       ce_sck_expected;
        reg       rst_sck_expected;
        reg       ld_osr_expected;
        reg       miso_sampled;

        // Compute CE counter next value and CE expected
        if (ld) begin
            ce_cntr_next = rRate_val;
            ce_expected = 1'b1;
        end else if (transfer_active && expected_SS === 1'b0) begin
            if (ce_counter == 8'd0) begin
                ce_cntr_next = rRate_val;
                ce_expected = 1'b1;
            end else begin
                ce_cntr_next = ce_counter - 8'd1;
                ce_expected = 1'b0;
            end
        end else begin
            ce_cntr_next = ce_counter;
            ce_expected = 1'b0;
        end

        // SCK generation
        rst_sck_expected = ld;
        ce_sck_expected = ce_expected;
        if (rst_sck_expected) begin
            sck_next = sck_level;
        end else if (ce_sck_expected) begin
            sck_next = ~expected_SCK;
        end else begin
            sck_next = expected_SCK;
        end

        // CE_OSR and CE_ISR use the NEW SCK value
        ce_osr_expected = (sck_next == cos_sck_level) && ce_sck_expected;
        ce_isr_expected = (sck_next == sck_inv_level) && ce_sck_expected;
        ce_bitcnt_expected = ce_osr_expected;

        // LD_OSR
        ld_osr_expected = tc_bitcnt && ce_osr_expected;

        // MOSI update (occurs on CE_OSR edge)
        if (ce_osr_expected && transfer_active) begin
            if (expected_dir) begin
                shift_reg_out = {1'b0, shift_reg_out[7:1]};
                expected_MOSI = shift_reg_out[0];
            end else begin
                shift_reg_out = {shift_reg_out[6:0], 1'b0};
                expected_MOSI = shift_reg_out[7];
            end
        end

        // MISO capture (occurs on CE_ISR edge)
        miso_sampled = MISO;
        if (ce_isr_expected && transfer_active) begin
            if (expected_dir) begin
                shift_reg_in = {miso_sampled, shift_reg_in[7:1]};
            end else begin
                shift_reg_in = {shift_reg_in[6:0], miso_sampled};
            end
        end

        // Bit counter
        if (ld) begin
            bit_count = 4'd7;
            tc_bitcnt = 1'b0;
        end else if (ce_bitcnt_expected && transfer_active) begin
            if (bit_count == 4'd0) begin
                bit_count = 4'd7;
                tc_bitcnt = 1'b1;
            end else begin
                bit_count = bit_count - 4'd1;
                tc_bitcnt = 1'b0;
            end
        end else begin
            tc_bitcnt = 1'b0;
        end

        // FRE and FWE
        if (tc_bitcnt && ce_osr_expected && DAV) begin
            expected_FRE = 1'b1;
            fre_pulsed = 1'b1;
        end
        if (rd_en && tc_bitcnt && ce_isr_expected) begin
            expected_FWE = 1'b1;
            fwe_pulsed = 1'b1;
        end

        // SS deassertion
        if (ld_osr_expected) begin
            expected_SS = 1'b1;
            transfer_active = 1'b0;
        end

        // Apply clock edge
        @(posedge Clk);

        // Update state after clock edge
        ce_counter = ce_cntr_next;
        expected_SCK = sck_next;
        ld = 1'b0;

        // Check outputs
        if (SCK !== expected_SCK)
            $fatal(1, "[REQ_SCK_GENERATION] FAIL: SCK mismatch. Expected %b, got %b at time %t",
                   expected_SCK, SCK, $time);
        if (SS !== expected_SS)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: SS mismatch. Expected %b, got %b at time %t",
                   expected_SS, SS, $time);
        if (transfer_active && expected_SS === 1'b0) begin
            if (MOSI !== expected_MOSI)
                $fatal(1, "[REQ_DATA_SHIFT_OUT] FAIL: MOSI mismatch. Expected %b, got %b at time %t",
                       expected_MOSI, MOSI, $time);
        end
        if (FRE !== expected_FRE)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: FRE mismatch. Expected %b, got %b at time %t",
                   expected_FRE, FRE, $time);
        if (FWE !== expected_FWE)
            $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FAIL: FWE mismatch. Expected %b, got %b at time %t",
                   expected_FWE, FWE, $time);

        // Clear one-cycle flags
        if (expected_FRE) expected_FRE = 1'b0;
        if (expected_FWE) expected_FWE = 1'b0;
    endtask

    // Task to complete a full transfer
    task automatic complete_transfer();
        while (expected_SS === 1'b0) begin
            run_spi_cycle();
        end
        // Wait one extra cycle for outputs to settle
        @(posedge Clk);
        if (rd_en) begin
            if (RD !== shift_reg_in)
                $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch. Expected %h, got %h",
                       shift_reg_in, RD);
        end
    endtask

    // Task to run a complete transfer with MISO pattern
    task automatic run_transfer_with_miso(
        input [8:0] td,
        input [7:0] miso_byte
    );
        reg [7:0] miso_shift;
        integer   bit_pos;
        reg       miso_bit;

        miso_shift = miso_byte;
        start_transfer(td, miso_shift[0]);

        // Drive MISO according to the pattern, synchronized to CE_ISR
        bit_pos = 0;
        while (expected_SS === 1'b0) begin
            // Before each cycle, set MISO to the next bit to be sampled
            if (expected_dir) begin
                // LSB-first: bits come out LSB first
                if (bit_pos < 8)
                    MISO = miso_shift[bit_pos];
            end else begin
                // MSB-first: bits come out MSB first
                if (bit_pos < 8)
                    MISO = miso_shift[7 - bit_pos];
            end
            run_spi_cycle();
            bit_pos = bit_pos + 1;
        end
    endtask

    // Initialize all signals
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        LSB = 1'b0;
        Mode = 2'b00;
        Rate = 3'd0;
        DAV = 1'b0;
        TD = 9'd0;
        MISO = 1'b0;
        test_num = 0;

        // Initialize expected state
        expected_dir = 1'b0;
        expected_mode = 2'b00;
        expected_rate = 3'd0;
        rRate_val = 8'd1;
        sck_level = 1'b0;
        sck_inv_level = 1'b0;
        cos_sck_level = 1'b0;
        transfer_active = 1'b0;
        bit_count = 4'd7;
        shift_reg_out = 8'd0;
        shift_reg_in = 8'd0;
        rd_en = 1'b0;
        expected_SCK = 1'b0;
        expected_SS = 1'b1;
        expected_MOSI = 1'b0;
        expected_FRE = 1'b0;
        expected_FWE = 1'b0;
        fwe_pulsed = 1'b0;
        fre_pulsed = 1'b0;
        ce_counter = 8'd0;
        ld = 1'b0;
        tc_bitcnt = 1'b0;

        // Apply reset
        apply_reset();

        // [REQ_RESET_INIT] Check reset values
        // Specification: internal registers and counters initialized to default states.
        // FRE and FWE should be 0 after reset.
        $display("Test %0d: Reset initialization check", test_num);
        if (FRE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FRE not 0 after reset");
        if (FWE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FWE not 0 after reset");
        // SCK should be at idle level (Mode 0 default = 0)
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: SCK not 0 after reset");
        test_num++;

        // [REQ_CONFIG_CAPTURE] Test configuration capture for all modes
        // Check SCK idle level during active transfer, not during idle configuration
        $display("Test %0d: Configuration capture - Mode 0, LSB=0, Rate=0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h100, 1'b0);
        // After starting transfer, SCK should be at idle level (0 for Mode 0)
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 0 for Mode 0");
        complete_transfer();
        test_num++;

        $display("Test %0d: Configuration capture - Mode 1, LSB=0, Rate=1", test_num);
        configure_dut(1'b0, 2'b01, 3'd1);
        start_transfer(9'h100, 1'b0);
        // Mode 1: CPOL=0, SCK idle = 0
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 0 for Mode 1");
        complete_transfer();
        test_num++;

        $display("Test %0d: Configuration capture - Mode 2, LSB=0, Rate=2", test_num);
        configure_dut(1'b0, 2'b10, 3'd2);
        start_transfer(9'h100, 1'b0);
        // Mode 2: CPOL=1, SCK idle = 1
        if (SCK !== 1'b1)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 1 for Mode 2");
        complete_transfer();
        test_num++;

        $display("Test %0d: Configuration capture - Mode 3, LSB=0, Rate=3", test_num);
        configure_dut(1'b0, 2'b11, 3'd3);
        start_transfer(9'h100, 1'b0);
        // Mode 3: CPOL=1, SCK idle = 1
        if (SCK !== 1'b1)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 1 for Mode 3");
        complete_transfer();
        test_num++;

        $display("Test %0d: Configuration capture - LSB=1, Mode=0, Rate=7", test_num);
        configure_dut(1'b1, 2'b00, 3'd7);
        start_transfer(9'h100, 1'b0);
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 0 for Mode 0 with LSB=1");
        complete_transfer();
        test_num++;

        // [REQ_LOAD_AND_START] Test load and start transfer
        $display("Test %0d: Load and start transfer - LSB-first, Mode 0, Rate 0", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        start_transfer(9'h1A5, 1'b0);
        if (SS !== 1'b0)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not asserted after load");
        test_num++;
        complete_transfer();
        if (SS !== 1'b1)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: SS not deasserted after transfer");

        // [REQ_DATA_SHIFT_OUT] and [REQ_DATA_SHIFT_IN] LSB-first transfer
        $display("Test %0d: LSB-first data shift out and in - Mode 0, Rate 0", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        run_transfer_with_miso(9'h155, 8'hFF);
        if (RD !== 8'hFF)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for all-ones MISO. Expected FF, got %h", RD);
        test_num++;

        // [REQ_DATA_SHIFT_OUT] MSB-first transfer
        $display("Test %0d: MSB-first data shift out and in - Mode 0, Rate 0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h0AA, 1'b0);
        complete_transfer();
        test_num++;

        // [REQ_FIFO_WRITE_ENABLE] Test FWE with rd_en=1
        $display("Test %0d: FIFO write enable with rd_en=1 - Mode 0, Rate 0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1FF, 1'b0);
        complete_transfer();
        test_num++;

        // [REQ_CLOCK_DIVIDER] Test different rates
        $display("Test %0d: Clock divider - Rate 1 (divide by 2)", test_num);
        configure_dut(1'b0, 2'b00, 3'd1);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("Test %0d: Clock divider - Rate 2 (divide by 4)", test_num);
        configure_dut(1'b0, 2'b00, 3'd2);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("Test %0d: Clock divider - Rate 7 (divide by 128)", test_num);
        configure_dut(1'b0, 2'b00, 3'd7);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        // [REQ_SCK_GENERATION] Test all SPI modes
        $display("Test %0d: SCK generation - Mode 0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("Test %0d: SCK generation - Mode 1", test_num);
        configure_dut(1'b0, 2'b01, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("Test %0d: SCK generation - Mode 2", test_num);
        configure_dut(1'b0, 2'b10, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("Test %0d: SCK generation - Mode 3", test_num);
        configure_dut(1'b0, 2'b11, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        // [REQ_BIT_COUNTING] Test bit counting
        $display("Test %0d: Bit counting - LSB-first, all zeros", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("Test %0d: Bit counting - MSB-first, all ones", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1FF, 1'b1);
        complete_transfer();
        test_num++;

        // [REQ_FRAME_COMPLETION] Test frame completion with DAV high
        $display("Test %0d: Frame completion with DAV high", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h155, 1'b0);
        DAV = 1'b1;
        complete_transfer();
        DAV = 1'b0;
        test_num++;

        // [REQ_LOAD_AND_START] Test idle without data
        $display("Test %0d: Idle without data", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        DAV = 1'b0;
        repeat (4) @(posedge Clk);
        if (SS !== 1'b1)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not high when idle");
        test_num++;

        // Back-to-back transfers
        $display("Test %0d: Back-to-back transfers", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1AA, 1'b1);
        complete_transfer();
        repeat (5) @(posedge Clk);
        start_transfer(9'h155, 1'b0);
        complete_transfer();
        test_num++;

        // MISO pattern test - alternating bits (0xAA)
        $display("Test %0d: MISO pattern - alternating bits (0xAA)", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        run_transfer_with_miso(9'h100, 8'hAA);
        if (RD !== 8'hAA)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for alternating MISO. Expected AA, got %h", RD);
        test_num++;

        // MISO pattern test - MSB-first with 0x55
        $display("Test %0d: MISO pattern - MSB-first 0x55", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        run_transfer_with_miso(9'h100, 8'h55);
        if (RD !== 8'h55)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for MSB-first 0x55. Expected 55, got %h", RD);
        test_num++;

        // Reset during transfer
        $display("Test %0d: Reset during transfer", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1FF, 1'b0);
        repeat (3) @(posedge Clk);
        Rst = 1'b1;
        repeat (8) @(posedge Clk);
        Rst = 1'b0;
        repeat (8) @(posedge Clk);
        if (FRE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FRE not 0 after reset during transfer");
        if (FWE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FWE not 0 after reset during transfer");
        test_num++;

        // Configuration change during idle
        $display("Test %0d: Configuration change during idle", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        repeat (2) @(posedge Clk);
        configure_dut(1'b1, 2'b11, 3'd7);
        repeat (2) @(posedge Clk);
        // Start a transfer to check SCK idle level after config change
        start_transfer(9'h100, 1'b0);
        if (SCK !== 1'b1)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not updated after config change");
        complete_transfer();
        test_num++;

        // All rate values
        $display("Test %0d: All rate values", test_num);
        for (int r = 0; r < 8; r++) begin
            configure_dut(1'b0, 2'b00, r[2:0]);
            start_transfer(9'h100, 1'b0);
            complete_transfer();
        end
        test_num++;

        // LSB-first with Mode 3
        $display("Test %0d: LSB-first with Mode 3", test_num);
        configure_dut(1'b1, 2'b11, 3'd0);
        run_transfer_with_miso(9'h1FF, 8'hA5);
        if (RD !== 8'hA5)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for LSB-first Mode 3. Expected A5, got %h", RD);
        test_num++;

        // MSB-first with Mode 1
        $display("Test %0d: MSB-first with Mode 1", test_num);
        configure_dut(1'b0, 2'b01, 3'd0);
        run_transfer_with_miso(9'h15A, 8'hA5);
        if (RD !== 8'hA5)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for MSB-first Mode 1. Expected A5, got %h", RD);
        test_num++;

        // Corner case: Rate 0 (divide by 1) with Mode 2
        $display("Test %0d: Rate 0, Mode 2, LSB-first", test_num);
        configure_dut(1'b1, 2'b10, 3'd0);
        run_transfer_with_miso(9'h1FF, 8'h00);
        if (RD !== 8'h00)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for all-zeros MISO. Expected 00, got %h", RD);
        test_num++;

        // Corner case: Maximum rate with Mode 3
        $display("Test %0d: Rate 7, Mode 3, MSB-first", test_num);
        configure_dut(1'b0, 2'b11, 3'd7);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
