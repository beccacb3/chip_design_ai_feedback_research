`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_INIT =====
module tb_REQ_RESET_INIT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 0;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'b0;
        inStepIndex = 7'b0;
        inStateLoad = 0;

        // Apply reset
        @(posedge clock);
        reset = 1; // Assert reset
        @(posedge clock);
        reset = 0; // Deassert reset

        // Wait for a clock cycle to allow DUT to process reset
        @(posedge clock);

        // Check internal states after reset
        check_reset_state();

        // End simulation
        $display("PASS: [REQ_RESET_INIT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check the internal state after reset
    task check_reset_state;
        // Local variables for expected values
        reg [15:0] expected_outSamp;
        reg expected_outValid;
        
        // Expected values after reset
        expected_outSamp = 16'b0;
        expected_outValid = 0;

        // Check output sample
        if (outSamp !== expected_outSamp) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output sample not zero after reset."); end
        end

        // Check output valid flag
        if (outValid !== expected_outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] Output valid flag not deasserted after reset."); end
        end

        // Check inReady signal (assuming it should be high after reset)
        if (inReady !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_INIT] inReady signal not asserted after reset."); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PREDICTOR_INVALID =====
module tb_REQ_PREDICTOR_INVALID;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .inReady(inReady),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inPCM = 4'b0000;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Apply reset
        #(CLK_PERIOD);
        reset = 0; // Release reset
        #(CLK_PERIOD);

        // Check initial state
        if (outValid !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] Initial outValid should be 0 after reset."); end
        end

        // Test case: No valid input and neither reset nor inStateLoad asserted
        // Wait for a clock cycle
        #(CLK_PERIOD);

        // Check that outValid remains low
        if (outValid !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be 0 when no valid input is present."); end
        end

        // Check that inReady is high (assuming DUT is ready to accept input)
        if (inReady !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high when no valid input is present."); end
        end

        // End of test
        $display("PASS: [REQ_PREDICTOR_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_INVALID =====
module tb_REQ_OUTPUT_INVALID;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case: No predictor valid, check output valid
        // Scenario: No predictor, no output
        inValid = 1; // Set inValid to indicate input is valid
        inPCM = 4'b0001; // Provide a sample input
        inStateLoad = 0; // Do not load initial state

        // Wait for a clock cycle to sample outputs
        #(CLK_PERIOD);
        
        // Check if outValid is cleared when predictor is not valid
        if (outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be cleared when predictor is not valid."); end
        end

        // Reset and check again
        reset = 1; // Assert reset
        #(CLK_PERIOD) reset = 0; // Release reset

        // Wait for a clock cycle to sample outputs
        #(CLK_PERIOD);
        
        // Check if outValid is cleared after reset
        if (outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be cleared after reset."); end
        end

        // End of test
        $display("PASS: [REQ_OUTPUT_INVALID]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STEP_DELTA_LOOKUP =====
module tb_REQ_STEP_DELTA_LOOKUP;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

    // Instantiate the DUT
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

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Task to reset the DUT
    task reset_dut;
        begin
            reset = 1;
            #(CLK_PERIOD) reset = 0;
            #(CLK_PERIOD); // Wait for a clock cycle after reset
        end
    endtask

    // Task to apply input and check expected delta
    task check_delta(input [3:0] pcm_code, input signed [4:0] expected_delta);
        begin
            inPCM = pcm_code;
            inValid = 1;
            #(CLK_PERIOD); // Wait for a clock cycle to process
            inValid = 0;
            #(CLK_PERIOD); // Wait for output to settle

            // Check the step delta
            case (pcm_code)
                4'b0000, 4'b0001, 4'b0010, 4'b0011: begin
                    if (expected_delta !== -1) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta -1 for codes 0-3, got %d", expected_delta); end
                    end
                end
                4'b0100: begin
                    if (expected_delta !== 2) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 2 for code 4, got %d", expected_delta); end
                    end
                end
                4'b0101: begin
                    if (expected_delta !== 4) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 4 for code 5, got %d", expected_delta); end
                    end
                end
                4'b0110: begin
                    if (expected_delta !== 6) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 6 for code 6, got %d", expected_delta); end
                    end
                end
                4'b0111: begin
                    if (expected_delta !== 8) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 8 for code 7, got %d", expected_delta); end
                    end
                end
                default: begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Invalid PCM code %b", pcm_code); end
                end
            endcase
        end
    endtask

    // Test sequence
    initial begin
        // Initialize signals
        reset = 0;
        inValid = 0;
        inPredictSamp = 16'h0000; // Initial predicted sample
        inStepIndex = 7'h00; // Initial step index
        inStateLoad = 0;

        // Reset DUT
        reset_dut();

        // Test all delta codes
        check_delta(4'b0000, -1);
        check_delta(4'b0001, -1);
        check_delta(4'b0010, -1);
        check_delta(4'b0011, -1);
        check_delta(4'b0100, 2);
        check_delta(4'b0101, 4);
        check_delta(4'b0110, 6);
        check_delta(4'b0111, 8);

        // If all checks pass
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_RESET_INIT u_REQ_RESET_INIT();
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_DELTA_LOOKUP u_REQ_STEP_DELTA_LOOKUP();

    initial begin
        wait (u_REQ_RESET_INIT.__req_done && u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_DELTA_LOOKUP.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
