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

        // Test valid input with positive overflow
        test_predictor_update(4'b0111, 16'h7FFF, 7'h00, MAX_POSITIVE_VALUE); // Expect saturation to MAX_POSITIVE_VALUE

        // Test valid input with negative overflow
        test_predictor_update(4'b1000, 16'h8000, 7'h00, MAX_NEGATIVE_VALUE); // Expect saturation to MAX_NEGATIVE_VALUE

        // Test valid input with normal operation
        test_predictor_update(4'b0001, 16'h0000, 7'h00, 16'h0001); // Expect normal update to 1

        // End simulation
        $display("PASS: [REQ_PREDICTOR_UPDATE]");
        $finish;
    end

    // Task to test predictor update
    task test_predictor_update(input logic [3:0] pcm_input, input logic [15:0] initial_predictor, input logic [6:0] step_index, input logic [15:0] expected_output);
        begin
            // Load initial state
            inPredictSamp = initial_predictor;
            inStepIndex = step_index;
            inStateLoad = 1;
            #10 inStateLoad = 0; // Load state

            // Provide valid input
            inPCM = pcm_input;
            inValid = 1;
            #10 inValid = 0; // Assert valid for one clock cycle

            // Wait for output to settle
            #10;

            // Check output
            if (outValid) begin
                if (outSamp !== expected_output) begin
                    $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] Expected outSamp = %0h, got %0h", expected_output, outSamp);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_PREDICTOR_UPDATE] outValid not asserted after processing");
            end
        end
    endtask

endmodule
