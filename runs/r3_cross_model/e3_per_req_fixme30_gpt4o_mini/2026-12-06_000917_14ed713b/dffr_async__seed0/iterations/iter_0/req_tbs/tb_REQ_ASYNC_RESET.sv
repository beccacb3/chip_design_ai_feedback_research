module tb_REQ_ASYNC_RESET;

    parameter SIZE = 1;
    reg [SIZE-1:0] din;
    reg clk;
    reg rst;
    reg se;
    reg [SIZE-1:0] si;
    wire [SIZE-1:0] q;
    wire [SIZE-1:0] so;

    // Instantiate the DUT
    dffr_async #(.SIZE(SIZE)) dut (
        .din(din),
        .clk(clk),
        .rst(rst),
        .q(q),
        .se(se),
        .si(si),
        .so(so)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to check output values
    task check_output;
        input [SIZE-1:0] expected_q;
        input [SIZE-1:0] expected_so;
        begin
            if (q !== expected_q) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected q = %b, got q = %b", expected_q, q);
            end
            if (so !== expected_so) begin
                $fatal(1, "FAIL: [REQ_ASYNC_RESET] Expected so = %b, got so = %b", expected_so, so);
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        din = 1'b0;
        rst = 1'b0;
        se = 1'b0;
        si = {SIZE{1'b0}};
        
        // Test reset when clock is low
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Test reset when clock is high
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Test reset in normal mode
        din = 1'b1; // Set din to 1
        #10; // Wait for clock edge
        check_output(1'b1, 1'b1); // Check outputs
        
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Test reset in scan mode
        se = 1'b1; // Enable scan mode
        si = 1'b1; // Set scan input to 1
        #10; // Wait for clock edge
        check_output(1'b1, 1'b1); // Check outputs
        
        rst = 1'b1; // Assert reset
        #1; // Wait for a time unit
        check_output({SIZE{1'b0}}, {SIZE{1'b0}}); // Check outputs
        rst = 1'b0; // Deassert reset
        #10; // Wait for some time

        // Final check to ensure all tests passed
        $display("PASS: [REQ_ASYNC_RESET]");
        $finish;
    end

endmodule
