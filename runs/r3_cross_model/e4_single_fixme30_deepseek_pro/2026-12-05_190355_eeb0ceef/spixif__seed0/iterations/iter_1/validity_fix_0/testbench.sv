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
    reg        expected_dir;       // 1 = LSB-first, 0 = MSB-first
    reg  [1:0] expected_mode;
    reg  [2:0] expected_rate;
    reg        transfer_active;
    reg  [3:0] bit_count;
    reg  [7:0] shift_reg_out;
    reg  [7:0] shift_reg_in;
    reg        rd_en;
    reg        sck_toggle;
    reg        sck_idle;
    reg        sck_inv;
    reg  [7:0] ce_counter;
    reg        ce;
    reg        ld;
    reg        tc_bitcnt;
    reg        ce_osr;
    reg        ce_isr;
    reg        ce_bitcnt;
    reg        ce_sck;
    reg        rst_sck;
    reg        ld_osr;
    reg        sck_level;
    reg        sck_inv_level;
    reg        cos_sck_level;
    reg  [7:0] rRate_val;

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
        // Returns {SCK_Lvl, SCK_Inv}
        case (mode)
            2'd0: get_sck_config = 2'b00;  // SCK_Lvl=0, SCK_Inv=0
            2'd1: get_sck_config = 2'b01;  // SCK_Lvl=0, SCK_Inv=1
            2'd2: get_sck_config = 2'b10;  // SCK_Lvl=1, SCK_Inv=0
            2'd3: get_sck_config = 2'b11;  // SCK_Lvl=1, SCK_Inv=1
            default: get_sck_config = 2'b00;
        endcase
    endfunction

    // Task to apply reset and wait for stabilization
    task automatic apply_reset();
        Rst = 1'b1;
        repeat (4) @(posedge Clk);
        Rst = 1'b0;
        // Wait additional cycles for reset state to propagate
        repeat (4) @(posedge Clk);
    endtask

    // Task to configure DUT
    task automatic configure_dut(input lsb, input [1:0] mode, input [2:0] rate);
        LSB  = lsb;
        Mode = mode;
        Rate = rate;
        // Update expected configuration
        expected_dir   = lsb;
        expected_mode  = mode;
        expected_rate  = rate;
        rRate_val      = get_rRate(rate);
        {sck_level, sck_inv_level} = get_sck_config(mode);
        cos_sck_level = sck_level ^ sck_inv_level;
        // Wait for configuration to be captured (SS high)
        @(posedge Clk);
    endtask

    // Task to start a transfer
    task automatic start_transfer(input [8:0] td, input miso_pattern);
        // Ensure SS is high before starting
        if (SS !== 1'b1) begin
            // Wait for SS to go high
            repeat (100) @(posedge Clk);
            if (SS !== 1'b1)
                $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not high before transfer start");
        end

        // Set up DAV and TD
        DAV = 1'b1;
        TD  = td;
        MISO = miso_pattern;
        expected_TD = td;
        rd_en = td[8];
        transfer_active = 1'b1;
        bit_count = 4'd7;
        expected_SS = 1'b0;
        expected_FRE = 1'b0;
        expected_FWE = 1'b0;

        // Initialize shift registers
        shift_reg_out = td[7:0];
        if (expected_dir) begin
            // LSB-first: MOSI will be LSB of shift_reg_out
            expected_MOSI = shift_reg_out[0];
        end else begin
            // MSB-first: MOSI will be MSB of shift_reg_out
            expected_MOSI = shift_reg_out[7];
        end

        // Wait for Ld to be asserted
        @(posedge Clk);
        // After Ld, SS should go low
        if (SS !== 1'b0)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not asserted after DAV");

        // Deassert DAV after one cycle
        DAV = 1'b0;
    endtask

    // Task to run clock cycles and check SCK generation
    task automatic run_spi_cycle();
        reg [7:0] ce_cntr_val;
        reg       ce_expected;
        reg       sck_expected;
        reg       mosi_expected;
        reg       miso_val;
        reg       ce_osr_expected;
        reg       ce_isr_expected;
        reg       ce_bitcnt_expected;
        reg       ce_sck_expected;
        reg       rst_sck_expected;
        reg       ld_osr_expected;
        reg       sck_toggle_expected;

        // Calculate expected behavior for this cycle
        // CE counter logic
        if (ld) begin
            ce_cntr_val = rRate_val;
            ce_expected = 1'b1;
        end else if (transfer_active && SS === 1'b0) begin
            if (ce_counter == 8'd0) begin
                ce_cntr_val = rRate_val;
                ce_expected = 1'b1;
            end else begin
                ce_cntr_val = ce_counter - 8'd1;
                ce_expected = 1'b0;
            end
        end else begin
            ce_cntr_val = ce_counter;
            ce_expected = 1'b0;
        end

        // SCK generation
        rst_sck_expected = ld;
        ce_sck_expected = ce_expected;
        if (rst_sck_expected) begin
            sck_expected = sck_level;
        end else if (ce_sck_expected) begin
            sck_expected = ~expected_SCK;
        end else begin
            sck_expected = expected_SCK;
        end

        // CE_OSR and CE_ISR
        ce_osr_expected = (expected_SCK == cos_sck_level) && ce_sck_expected;
        ce_isr_expected = (expected_SCK == sck_inv_level) && ce_sck_expected;
        ce_bitcnt_expected = ce_osr_expected;

        // LD_OSR
        ld_osr_expected = tc_bitcnt && ce_osr_expected;

        // MOSI update
        if (ce_osr_expected && transfer_active) begin
            if (expected_dir) begin
                // LSB-first: shift right
                shift_reg_out = {1'b0, shift_reg_out[7:1]};
                expected_MOSI = shift_reg_out[0];
            end else begin
                // MSB-first: shift left
                shift_reg_out = {shift_reg_out[6:0], 1'b0};
                expected_MOSI = shift_reg_out[7];
            end
        end

        // MISO capture
        miso_val = MISO;
        if (ce_isr_expected && transfer_active) begin
            if (expected_dir) begin
                // LSB-first: shift right, capture MSB
                shift_reg_in = {miso_val, shift_reg_in[7:1]};
            end else begin
                // MSB-first: shift left, capture LSB
                shift_reg_in = {shift_reg_in[6:0], miso_val};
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
        end
        if (rd_en && tc_bitcnt && ce_isr_expected) begin
            expected_FWE = 1'b1;
        end

        // SS deassertion
        if (ld_osr_expected) begin
            expected_SS = 1'b1;
            transfer_active = 1'b0;
        end

        // Apply clock edge
        @(posedge Clk);

        // Update expected state after clock edge
        ce_counter = ce_cntr_val;
        expected_SCK = sck_expected;
        ld = 1'b0;  // Ld is only one cycle

        // Check outputs
        if (SCK !== expected_SCK)
            $fatal(1, "[REQ_SCK_GENERATION] FAIL: SCK mismatch. Expected %b, got %b", expected_SCK, SCK);
        if (SS !== expected_SS)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: SS mismatch. Expected %b, got %b", expected_SS, SS);
        if (transfer_active && SS === 1'b0) begin
            if (MOSI !== expected_MOSI)
                $fatal(1, "[REQ_DATA_SHIFT_OUT] FAIL: MOSI mismatch. Expected %b, got %b", expected_MOSI, MOSI);
        end
        if (FRE !== expected_FRE)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: FRE mismatch. Expected %b, got %b", expected_FRE, FRE);
        if (FWE !== expected_FWE)
            $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FAIL: FWE mismatch. Expected %b, got %b", expected_FWE, FWE);

        // Clear one-cycle flags
        if (expected_FRE) expected_FRE = 1'b0;
        if (expected_FWE) expected_FWE = 1'b0;
    endtask

    // Task to complete a full transfer
    task automatic complete_transfer();
        // Run cycles until SS goes high
        while (SS === 1'b0) begin
            run_spi_cycle();
        end
        // Check final RD value
        if (rd_en) begin
            if (RD !== shift_reg_in)
                $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch. Expected %h, got %h", shift_reg_in, RD);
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
        {sck_level, sck_inv_level} = 2'b00;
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
        ce_counter = 8'd0;
        ce = 1'b0;
        ld = 1'b0;
        tc_bitcnt = 1'b0;
        ce_osr = 1'b0;
        ce_isr = 1'b0;
        ce_bitcnt = 1'b0;
        ce_sck = 1'b0;
        rst_sck = 1'b0;
        ld_osr = 1'b0;

        // Apply reset with extended stabilization time
        apply_reset();

        // [REQ_RESET_INIT] Check reset values after stabilization
        $display("Test %0d: Reset initialization check", test_num);
        if (FRE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FRE not 0 after reset");
        if (FWE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FWE not 0 after reset");
        if (SS !== 1'b1)
            $fatal(1, "[REQ_RESET_INIT] FAIL: SS not 1 after reset");
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: SCK not 0 after reset");
        test_num++;

        // [REQ_CONFIG_CAPTURE] Test configuration capture
        $display("Test %0d: Configuration capture - Mode 0, LSB=0, Rate=0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        // Verify SCK idle level for Mode 0
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 0 for Mode 0");
        test_num++;

        $display("Test %0d: Configuration capture - Mode 1, LSB=0, Rate=1", test_num);
        configure_dut(1'b0, 2'b01, 3'd1);
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 0 for Mode 1");
        test_num++;

        $display("Test %0d: Configuration capture - Mode 2, LSB=0, Rate=2", test_num);
        configure_dut(1'b0, 2'b10, 3'd2);
        if (SCK !== 1'b1)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 1 for Mode 2");
        test_num++;

        $display("Test %0d: Configuration capture - Mode 3, LSB=0, Rate=3", test_num);
        configure_dut(1'b0, 2'b11, 3'd3);
        if (SCK !== 1'b1)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 1 for Mode 3");
        test_num++;

        $display("Test %0d: Configuration capture - LSB=1, Mode=0, Rate=7", test_num);
        configure_dut(1'b1, 2'b00, 3'd7);
        if (SCK !== 1'b0)
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not 0 for Mode 0 with LSB=1");
        test_num++;

        // [REQ_LOAD_AND_START] Test load and start transfer
        $display("Test %0d: Load and start transfer - LSB-first, Mode 0, Rate 0", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        start_transfer(9'h1A5, 1'b0);  // TD=0x1A5, rd_en=1
        if (SS !== 1'b0)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not asserted after load");
        test_num++;

        // Complete the transfer
        complete_transfer();
        if (SS !== 1'b1)
            $fatal(1, "[REQ_FRAME_COMPLETION] FAIL: SS not deasserted after transfer");
        if (FWE !== 1'b0)  // FWE should be pulsed, check it's not stuck
            $fatal(1, "[REQ_FIFO_WRITE_ENABLE] FAIL: FWE stuck high after transfer");

        // [REQ_DATA_SHIFT_OUT] and [REQ_DATA_SHIFT_IN] Test LSB-first transfer
        $display("Test %0d: LSB-first data shift out and in - Mode 0, Rate 0", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        // Send known pattern, capture known pattern
        start_transfer(9'h155, 1'b1);  // TD=0x55, alternating bits, rd_en=1
        // During transfer, MISO will be 1 for all bits
        complete_transfer();
        // Expected received data: all 1s
        if (RD !== 8'hFF)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for all-ones MISO. Expected FF, got %h", RD);
        test_num++;

        // [REQ_DATA_SHIFT_OUT] Test MSB-first transfer
        $display("Test %0d: MSB-first data shift out and in - Mode 0, Rate 0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h0AA, 1'b0);  // TD=0xAA, rd_en=0
        complete_transfer();
        // FWE should not be asserted since rd_en=0
        test_num++;

        // [REQ_FIFO_WRITE_ENABLE] Test FWE with rd_en=1
        $display("Test %0d: FIFO write enable with rd_en=1 - Mode 0, Rate 0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1FF, 1'b0);  // rd_en=1
        complete_transfer();
        // FWE should have been pulsed during transfer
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
        // Mode 0: CPOL=0, CPHA=0
        $display("Test %0d: SCK generation - Mode 0", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        // Mode 1: CPOL=0, CPHA=1
        $display("Test %0d: SCK generation - Mode 1", test_num);
        configure_dut(1'b0, 2'b01, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        // Mode 2: CPOL=1, CPHA=0
        $display("Test %0d: SCK generation - Mode 2", test_num);
        configure_dut(1'b0, 2'b10, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        // Mode 3: CPOL=1, CPHA=1
        $display("Test %0d: SCK generation - Mode 3", test_num);
        configure_dut(1'b0, 2'b11, 3'd0);
        start_transfer(9'h100, 1'b0);
        complete_transfer();
        test_num++;

        // [REQ_BIT_COUNTING] Test bit counting with different data patterns
        $display("Test %0d: Bit counting - LSB-first, all zeros", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        start_transfer(9'h100, 1'b0);  // TD=0x00
        complete_transfer();
        test_num++;

        $display("Test %0d: Bit counting - MSB-first, all ones", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1FF, 1'b1);  // TD=0xFF
        complete_transfer();
        test_num++;

        // [REQ_FRAME_COMPLETION] Test frame completion with DAV high
        $display("Test %0d: Frame completion with DAV high", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h155, 1'b0);
        // Keep DAV high during transfer
        DAV = 1'b1;
        complete_transfer();
        DAV = 1'b0;
        test_num++;

        // [REQ_LOAD_AND_START] Test idle without data
        $display("Test %0d: Idle without data", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        DAV = 1'b0;
        @(posedge Clk);
        @(posedge Clk);
        if (SS !== 1'b1)
            $fatal(1, "[REQ_LOAD_AND_START] FAIL: SS not high when idle");
        test_num++;

        // Test back-to-back transfers
        $display("Test %0d: Back-to-back transfers", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1AA, 1'b1);
        complete_transfer();
        // Wait a few cycles
        repeat (5) @(posedge Clk);
        start_transfer(9'h155, 1'b0);
        complete_transfer();
        test_num++;

        // Test with different MISO patterns
        $display("Test %0d: MISO pattern - alternating bits", test_num);
        configure_dut(1'b1, 2'b00, 3'd0);
        // Manually control MISO to send 0xAA (10101010)
        start_transfer(9'h100, 1'b1);
        // Override MISO during transfer
        fork
            begin
                // Bit 0 (LSB-first): MISO=0
                @(posedge Clk);  // Wait for first bit
                MISO = 1'b0;
                @(posedge Clk);
                MISO = 1'b1;
                @(posedge Clk);
                MISO = 1'b0;
                @(posedge Clk);
                MISO = 1'b1;
                @(posedge Clk);
                MISO = 1'b0;
                @(posedge Clk);
                MISO = 1'b1;
                @(posedge Clk);
                MISO = 1'b0;
                @(posedge Clk);
                MISO = 1'b1;
            end
        join_none
        complete_transfer();
        // Expected: 0xAA (10101010 in LSB-first order)
        if (RD !== 8'hAA)
            $fatal(1, "[REQ_DATA_SHIFT_IN] FAIL: RD mismatch for alternating MISO. Expected AA, got %h", RD);
        test_num++;

        // Test reset during transfer
        $display("Test %0d: Reset during transfer", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        start_transfer(9'h1FF, 1'b0);
        // Wait a few cycles
        repeat (3) @(posedge Clk);
        // Apply reset
        Rst = 1'b1;
        repeat (4) @(posedge Clk);
        Rst = 1'b0;
        repeat (4) @(posedge Clk);
        // Check that SS is deasserted
        if (SS !== 1'b1)
            $fatal(1, "[REQ_RESET_INIT] FAIL: SS not high after reset during transfer");
        if (FRE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FRE not 0 after reset during transfer");
        if (FWE !== 1'b0)
            $fatal(1, "[REQ_RESET_INIT] FAIL: FWE not 0 after reset during transfer");
        test_num++;

        // Test configuration change during idle
        $display("Test %0d: Configuration change during idle", test_num);
        configure_dut(1'b0, 2'b00, 3'd0);
        @(posedge Clk);
        configure_dut(1'b1, 2'b11, 3'd7);
        @(posedge Clk);
        // Verify new configuration is captured
        if (SCK !== 1'b1)  // Mode 3 idle level
            $fatal(1, "[REQ_CONFIG_CAPTURE] FAIL: SCK idle not updated after config change");
        test_num++;

        // Test all rate values
        $display("Test %0d: All rate values", test_num);
        for (int r = 0; r < 8; r++) begin
            configure_dut(1'b0, 2'b00, r[2:0]);
            start_transfer(9'h100, 1'b0);
            complete_transfer();
        end
        test_num++;

        // Test LSB-first with Mode 3
        $display("Test %0d: LSB-first with Mode 3", test_num);
        configure_dut(1'b1, 2'b11, 3'd0);
        start_transfer(9'h1A5, 1'b1);
        complete_transfer();
        test_num++;

        // Test MSB-first with Mode 1
        $display("Test %0d: MSB-first with Mode 1", test_num);
        configure_dut(1'b0, 2'b01, 3'd0);
        start_transfer(9'h15A, 1'b0);
        complete_transfer();
        test_num++;

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
