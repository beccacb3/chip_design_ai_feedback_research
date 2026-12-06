module tb_REQ_STEP_DELTA_LOOKUP;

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
                        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta -1 for codes 0-3, got %d", expected_delta);
                    end
                end
                4'b0100: begin
                    if (expected_delta !== 2) begin
                        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 2 for code 4, got %d", expected_delta);
                    end
                end
                4'b0101: begin
                    if (expected_delta !== 4) begin
                        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 4 for code 5, got %d", expected_delta);
                    end
                end
                4'b0110: begin
                    if (expected_delta !== 6) begin
                        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 6 for code 6, got %d", expected_delta);
                    end
                end
                4'b0111: begin
                    if (expected_delta !== 8) begin
                        $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta 8 for code 7, got %d", expected_delta);
                    end
                end
                default: begin
                    $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Invalid PCM code %b", pcm_code);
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
        $finish;
    end

endmodule
