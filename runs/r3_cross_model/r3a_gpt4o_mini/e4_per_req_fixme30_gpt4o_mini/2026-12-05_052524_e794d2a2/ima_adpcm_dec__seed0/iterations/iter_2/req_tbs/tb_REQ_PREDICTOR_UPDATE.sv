module tb_REQ_PREDICTOR_UPDATE;

    // Parameters
    localparam MAX_POSITIVE_VALUE = 16'h7FFF; // Maximum positive value for 16-bit signed
    localparam MAX_NEGATIVE_VALUE = 16'h8000; // Maximum negative value for 16-bit signed

    // DUT signals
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
        .outSamp(outSamp),
        .outValid(outValid),
        .inReady(inReady)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inPCM = 4'b0000;

        // Release reset
        #10 reset = 0;

        // Test valid_input_positive_overflow
        test_predictor_update(4'b0111, 16'h7FFF, 7'h00); // Expect saturation to MAX_POSITIVE_VALUE

        // Test valid_input_negative_overflow
        test_predictor_update(4'b1000, 16'h8000, 7'h00); // Expect saturation to MAX_NEGATIVE_VALUE

        // Test valid_input_normal
        test_predictor_update(4'b0010, 16'h0001, 7'h00); // Expect normal update

        // End of tests
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

    // Task to test predictor update
    task test_predictor_update(input logic [3:0] pcm_input, input logic [15:0] initial_predictor, input logic [6:0] step_index);
        logic [15:0] expected_output;
        logic [15:0] dequantized_value;
        begin
            // Load initial state
            inPredictSamp = initial_predictor;
            inStepIndex = step_index;
            inStateLoad = 1;
            #10 inStateLoad = 0; // Load state

            // Apply valid input
            inPCM = pcm_input;
            inValid = 1;
            #10; // Wait one clock cycle for processing
            inValid = 0; // Deassert valid

            // Wait for output to settle
            #10;

            // Check output validity
            if (!outValid) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Output not valid after processing input");
            end

            // Calculate expected output based on the input and initial predictor
            dequantized_value = dequantize(pcm_input);
            expected_output = initial_predictor + dequantized_value;

            // Saturate expected output if necessary
            if (expected_output > MAX_POSITIVE_VALUE) begin
                expected_output = MAX_POSITIVE_VALUE; // Saturate to max positive
            end else if (expected_output < MAX_NEGATIVE_VALUE) begin
                expected_output = MAX_NEGATIVE_VALUE; // Saturate to max negative
            end

            // Check output against expected value
            if (outSamp !== expected_output) begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Unexpected output sample for input: %b, expected: %h, got: %h", pcm_input, expected_output, outSamp);
            end
        end
    endtask

    // Function to dequantize based on input PCM
    function logic [15:0] dequantize(input logic [3:0] pcm);
        begin
            // Dequantization logic based on the input PCM value
            case (pcm)
                4'b0000: dequantize = 0;
                4'b0001: dequantize = 1;
                4'b0010: dequantize = 2;
                4'b0111: dequantize = 16'h7FFF; // Positive overflow case
                4'b1000: dequantize = 16'h8000; // Negative overflow case
                default: dequantize = 0;
            endcase
        end
    endfunction

endmodule
