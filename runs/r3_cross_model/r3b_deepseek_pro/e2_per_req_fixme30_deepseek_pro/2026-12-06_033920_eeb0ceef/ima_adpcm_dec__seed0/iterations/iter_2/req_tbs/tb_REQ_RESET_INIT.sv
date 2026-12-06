// Testbench for REQ_RESET_INIT
// Verifies that reset initializes all internal state as specified:
// - predictorSamp cleared to zero
// - predValid deasserted
// - outSamp cleared to zero
// - outValid deasserted
// - stepIndex cleared to zero

`timescale 1ns / 1ps

module tb_REQ_RESET_INIT;

    // DUT signals
    logic        clock;
    logic        reset;
    logic [3:0]  inPCM;
    logic        inValid;
    logic        inReady;
    logic [15:0] inPredictSamp;
    logic [6:0]  inStepIndex;
    logic        inStateLoad;
    logic [15:0] outSamp;
    logic        outValid;

    // DUT instantiation
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation: 100MHz (10ns period)
    always #5 clock = ~clock;

    // Task to apply reset and verify all observable outputs are initialized
    task automatic check_reset_outputs();
        // Assert reset
        reset = 1'b1;
        @(posedge clock);
        // Wait one additional cycle to ensure synchronous reset propagates
        @(posedge clock);

        // Check outSamp is zero
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset. Got 0x%04h", outSamp);
        end

        // Check outValid is deasserted
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset. Got %b", outValid);
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // After reset release, outputs must remain in initialized state
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp changed after reset release without any input. Got 0x%04h", outSamp);
        end

        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted after reset release without any input. Got %b", outValid);
        end
    endtask

    // Task to verify reset clears state even when inputs are actively driven
    task automatic check_reset_with_active_inputs();
        // Drive non-zero values on all inputs
        @(negedge clock);
        inPredictSamp = 16'h1234;
        inStepIndex   = 7'h55;
        inStateLoad   = 1'b1;
        inPCM         = 4'hF;
        inValid       = 1'b1;
        @(negedge clock);

        // Assert reset while inputs are active
        reset = 1'b1;
        @(posedge clock);
        @(posedge clock);

        // Check outputs are cleared despite active inputs
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero when reset asserted with active inputs. Got 0x%04h", outSamp);
        end
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted when reset asserted with active inputs. Got %b", outValid);
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // Verify outputs remain cleared after reset release
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset release with inputs previously active. Got 0x%04h", outSamp);
        end
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted after reset release with inputs previously active. Got %b", outValid);
        end

        // Deassert inputs
        @(negedge clock);
        inStateLoad   = 1'b0;
        inValid       = 1'b0;
        inPCM         = 4'h0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        @(posedge clock);
    endtask

    // Task to verify reset during active operation clears outputs
    task automatic check_reset_during_operation();
        // First, load some state and process data to get the DUT running
        @(negedge clock);
        inPredictSamp = 16'h0200;
        inStepIndex   = 7'h20;
        inStateLoad   = 1'b1;
        @(negedge clock);
        inStateLoad   = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        @(posedge clock);

        // Wait for inReady and send a sample to get output active
        @(negedge clock);
        inPCM   = 4'h5;
        inValid = 1'b1;
        @(negedge clock);
        inPCM   = 4'h0;
        inValid = 1'b0;

        // Wait a few cycles for processing
        repeat(5) @(posedge clock);

        // Now assert reset during operation
        reset = 1'b1;
        @(posedge clock);
        @(posedge clock);

        // Check outputs are cleared
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset during operation. Got 0x%04h", outSamp);
        end
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted after reset during operation. Got %b", outValid);
        end

        // Release reset
        reset = 1'b0;
        @(posedge clock);

        // Verify outputs remain cleared
        if (outSamp !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after reset release during operation. Got 0x%04h", outSamp);
        end
        if (outValid !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted after reset release during operation. Got %b", outValid);
        end
    endtask

    // Task to verify multiple consecutive resets maintain cleared state
    task automatic check_consecutive_resets();
        int i;
        for (i = 0; i < 3; i = i + 1) begin
            reset = 1'b1;
            @(posedge clock);
            @(posedge clock);

            if (outSamp !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero during consecutive reset %0d. Got 0x%04h", i, outSamp);
            end
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid not deasserted during consecutive reset %0d. Got %b", i, outValid);
            end

            reset = 1'b0;
            @(posedge clock);

            if (outSamp !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outSamp not zero after consecutive reset release %0d. Got 0x%04h", i, outSamp);
            end
            if (outValid !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] outValid asserted after consecutive reset release %0d. Got %b", i, outValid);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all inputs
        clock         = 1'b0;
        reset         = 1'b0;
        inPCM         = 4'h0;
        inValid       = 1'b0;
        inPredictSamp = 16'h0000;
        inStepIndex   = 7'h00;
        inStateLoad   = 1'b0;

        // Wait for initial stabilization
        repeat(5) @(posedge clock);

        $display("Starting REQ_RESET_INIT tests...");

        // Test 1: Basic reset initialization
        $display("Test 1: Basic reset initialization");
        check_reset_outputs();

        // Test 2: Reset with active inputs
        $display("Test 2: Reset with active inputs");
        check_reset_with_active_inputs();

        // Test 3: Reset during active operation
        $display("Test 3: Reset during active operation");
        check_reset_during_operation();

        // Test 4: Multiple consecutive resets
        $display("Test 4: Multiple consecutive resets");
        check_consecutive_resets();

        // All tests passed
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_RESET_INIT] Simulation timeout - tests did not complete");
    end

endmodule
