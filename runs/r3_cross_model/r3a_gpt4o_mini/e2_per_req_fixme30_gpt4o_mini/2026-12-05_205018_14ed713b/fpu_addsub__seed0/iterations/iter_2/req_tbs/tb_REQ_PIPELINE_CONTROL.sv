module tb_REQ_PIPELINE_CONTROL;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg clk;
    reg rst;
    reg enable;
    reg fpu_op;
    reg [1:0] rmode;
    reg [63:0] opa;
    reg [63:0] opb;
    wire [63:0] out;
    wire ready;

    // DUT Instance
    fpu_addsub dut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .fpu_op(fpu_op),
        .rmode(rmode),
        .opa(opa),
        .opb(opb),
        .out(out),
        .ready(ready)
    );

    // Clock Generation
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Test Procedure
    initial begin
        // Initialize signals
        rst = 1;
        enable = 0;
        fpu_op = 0; // Addition
        rmode = 2'b00; // Round to nearest
        opa = 64'h4000000000000000; // 2.0
        opb = 64'h4000000000000000; // 2.0

        // Release reset
        #(CLK_PERIOD) rst = 0;

        // Test pipeline advance
        enable = 1;
        #(CLK_PERIOD); // Wait one clock cycle
        check_pipeline_state(1); // Check after first cycle

        // Allow additional clock cycles for pipeline advancement
        repeat (2) begin
            #(CLK_PERIOD); // Wait one clock cycle
        end
        check_pipeline_state(3); // Check after pipeline completion
        check_ready_signal(1); // Check if ready is asserted

        // Test pipeline disabled
        enable = 0;
        #(CLK_PERIOD); // Wait one clock cycle
        check_pipeline_state(3); // Check state remains the same
        check_ready_signal(0); // Check if ready is deasserted

        // End simulation
        $display("PASS: [REQ_PIPELINE_CONTROL]");
        $finish;
    end

    // Check pipeline state
    task check_pipeline_state(input int expected_count);
        // This is a placeholder for the actual check
        // Replace with actual DUT internal state checking if possible
        // Assuming we can access the internal count register
        int actual_count = 0; // Replace with actual count retrieval logic
        if (expected_count != actual_count) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Pipeline state mismatch. Expected %0d, got %0d", expected_count, actual_count);
        end
    endtask

    // Check ready signal
    task check_ready_signal(input int expected_ready);
        if (ready !== expected_ready) begin
            $fatal(1, "FAIL: [REQ_PIPELINE_CONTROL] Ready signal mismatch. Expected %0d, got %0d", expected_ready, ready);
        end
    endtask

endmodule
