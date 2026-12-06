module tb_REQ_RESET_INIT;

    // DUT interface signals
    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    // Instantiate the DUT
    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset and check initial values
    task automatic check_reset_init();
        reg [7:0] rd_val;
        reg       fre_val;
        reg       fwe_val;
        reg       ss_val;
        reg       sck_val;
        reg       mosi_val;
        begin
            // Apply reset
            Rst = 1'b1;
            @(posedge Clk);
            #1; // small delay to allow outputs to settle

            // Sample outputs after reset
            rd_val  = RD;
            fre_val = FRE;
            fwe_val = FWE;
            ss_val  = SS;
            sck_val = SCK;
            mosi_val = MOSI;

            // Check all reset values according to specification:
            // "Upon assertion of the active-high reset signal Rst, all internal state
            //  registers and counters must be initialized to their reset values.
            //  This includes clearing the direction, clock configuration, rate, load,
            //  counter, shift registers, slave select, read enable, and FIFO flags."

            // FRE should be cleared (0)
            if (fre_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset. Expected 0, got %b", fre_val);
            end

            // FWE should be cleared (0)
            if (fwe_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset. Expected 0, got %b", fwe_val);
            end

            // SS should be deasserted (1) after reset
            if (ss_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS not deasserted after reset. Expected 1, got %b", ss_val);
            end

            // SCK should be at its idle level. According to SPI mode 0 (CPOL=0, CPHA=0),
            // SCK idle is low. Since Mode is 0 after reset, SCK should be 0.
            // However, the specification says "clearing the direction, clock configuration,
            // rate, load, counter, shift registers, slave select, read enable, and FIFO flags."
            // Mode is an input, but internal clock configuration registers are cleared.
            // SCK output should reflect the reset state of internal clock generation logic.
            // With internal clock configuration cleared, SCK should be 0.
            if (sck_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not at idle level after reset. Expected 0, got %b", sck_val);
            end

            // MOSI should be 0 after reset (shift register cleared)
            if (mosi_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not cleared after reset. Expected 0, got %b", mosi_val);
            end

            // RD should be 0 after reset (input shift register cleared)
            if (rd_val !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset. Expected 0, got %h", rd_val);
            end

            $display("PASS: [REQ_RESET_INIT] All outputs at correct reset values.");
        end
    endtask

    // Task to apply non-reset stimulus and then re-apply reset to verify
    // that reset overrides any previous state.
    task automatic check_reset_after_activity();
        reg [7:0] rd_val;
        reg       fre_val;
        reg       fwe_val;
        reg       ss_val;
        reg       sck_val;
        reg       mosi_val;
        begin
            // Release reset and apply some activity to change internal state
            Rst = 1'b0;
            // Configure some non-zero inputs
            LSB  = 1'b1;
            Mode = 2'b11;
            Rate = 3'b111;
            DAV  = 1'b1;
            TD   = 9'h1FF;
            MISO = 1'b1;

            // Run several clock cycles to allow internal state to change
            repeat (10) @(posedge Clk);
            #1;

            // Now apply reset again
            Rst = 1'b1;
            @(posedge Clk);
            #1;

            // Sample outputs after reset
            rd_val  = RD;
            fre_val = FRE;
            fwe_val = FWE;
            ss_val  = SS;
            sck_val = SCK;
            mosi_val = MOSI;

            // Verify all outputs are back to reset values
            if (fre_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after re-asserting reset. Expected 0, got %b", fre_val);
            end

            if (fwe_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after re-asserting reset. Expected 0, got %b", fwe_val);
            end

            if (ss_val !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS not deasserted after re-asserting reset. Expected 1, got %b", ss_val);
            end

            if (sck_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not at idle level after re-asserting reset. Expected 0, got %b", sck_val);
            end

            if (mosi_val !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not cleared after re-asserting reset. Expected 0, got %b", mosi_val);
            end

            if (rd_val !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after re-asserting reset. Expected 0, got %h", rd_val);
            end

            $display("PASS: [REQ_RESET_INIT] All outputs return to correct reset values after activity.");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs to known values
        Clk  = 1'b0;
        Rst  = 1'b0;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        // Wait a few clock cycles before starting tests
        repeat (5) @(posedge Clk);

        // Test 1: Check reset values from power-up with reset active
        $display("Running check_reset_init...");
        check_reset_init();

        // Test 2: Check reset after some activity
        $display("Running check_reset_after_activity...");
        check_reset_after_activity();

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
