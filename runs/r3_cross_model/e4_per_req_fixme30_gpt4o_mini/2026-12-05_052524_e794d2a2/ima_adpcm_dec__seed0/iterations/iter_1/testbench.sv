`timescale 1ns/1ps

// ===== Requirement Group: REQ_PREDICTOR_INVALID =====
module tb_REQ_PREDICTOR_INVALID;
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
        inValid = 0;
        inStateLoad = 0;
        inPCM = 4'b0000;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;

        // Apply reset
        #(CLK_PERIOD);
        reset = 0; // Release reset

        // Wait for a few clock cycles
        #(CLK_PERIOD * 5);

        // Check that outValid is low when no valid input is present
        if (outValid !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low when no valid input is present."); end
        end

        // Check that predictor valid flag is cleared
        if (inReady !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high when no valid input is present."); end
        end

        // Apply inStateLoad to load initial state
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary initial value
        inStepIndex = 7'b0000110;  // Arbitrary initial value
        #(CLK_PERIOD);
        inStateLoad = 0; // Release inStateLoad

        // Wait for a few clock cycles
        #(CLK_PERIOD * 5);

        // Check that outValid is still low when no valid input is present
        if (outValid !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] outValid should be low after loading state without valid input."); end
        end

        // Check that predictor valid flag is cleared
        if (inReady !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PREDICTOR_INVALID] inReady should be high after loading state without valid input."); end
        end

        // End of tests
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

        // Test case: No predictor valid, no output
        // Ensure outValid is low when predictor is not valid
        inValid = 1; // Set inValid to process input
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h1234; // Example initial predictor
        inStepIndex = 7'b0000001; // Example initial step index

        // Wait for a clock cycle to process the input
        #(CLK_PERIOD);
        inStateLoad = 0; // Clear state load signal

        // Check output validity
        if (outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Expected outValid to be low when predictor is not valid."); end
        end

        // Now simulate the condition where predictor is not valid
        inValid = 0; // Clear inValid to simulate no valid input
        #(CLK_PERIOD); // Wait for a clock cycle

        // Check that outValid remains low
        if (outValid) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Expected outValid to remain low after clearing inValid."); end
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
    reg         clock;
    reg         reset;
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
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test cases for delta codes
        check_delta_code(4'b0000, 5'd31); // delta_code_0
        check_delta_code(4'b0001, 5'd31); // delta_code_1
        check_delta_code(4'b0010, 5'd31); // delta_code_2
        check_delta_code(4'b0011, 5'd31); // delta_code_3
        check_delta_code(4'b0100, 5'd2);   // delta_code_4
        check_delta_code(4'b0101, 5'd4);   // delta_code_5
        check_delta_code(4'b0110, 5'd6);   // delta_code_6
        check_delta_code(4'b0111, 5'd8);   // delta_code_7

        // If all checks pass
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check delta codes
    task check_delta_code(input logic [3:0] code, input logic [4:0] expected_delta);
        begin
            // Apply input
            inPCM = code;
            inValid = 1;
            #(CLK_PERIOD); // Wait for a clock cycle
            inValid = 0; // Deassert inValid

            // Check the output after the valid signal is deasserted
            #(CLK_PERIOD); // Wait for output to settle

            // Check the expected delta
            if (dut.stepDelta !== expected_delta) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta %0d, got %0d for code %b", expected_delta, dut.stepDelta, code); end
            end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module ima_adpcm_dec_combined_tb;
    tb_REQ_PREDICTOR_INVALID u_REQ_PREDICTOR_INVALID();
    tb_REQ_OUTPUT_INVALID u_REQ_OUTPUT_INVALID();
    tb_REQ_STEP_DELTA_LOOKUP u_REQ_STEP_DELTA_LOOKUP();

    initial begin
        wait (u_REQ_PREDICTOR_INVALID.__req_done && u_REQ_OUTPUT_INVALID.__req_done && u_REQ_STEP_DELTA_LOOKUP.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
