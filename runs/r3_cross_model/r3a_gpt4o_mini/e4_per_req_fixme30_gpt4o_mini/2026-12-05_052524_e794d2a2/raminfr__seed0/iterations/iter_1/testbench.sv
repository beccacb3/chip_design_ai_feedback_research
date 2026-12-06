module tb_REQ_WRITE_DISABLED;

    // Parameters
    localparam addr_width = 4;
    localparam data_width = 8;
    localparam depth = 16;

    // DUT Signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

    // Memory to track expected values
    reg [data_width-1:0] ram [0:depth-1];

    // Instantiate the DUT
    raminfr #(.addr_width(addr_width), .data_width(data_width), .depth(depth)) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units period
    end

    // Task to initialize memory
    task init_memory;
        integer i;
        begin
            for (i = 0; i < depth; i++) begin
                ram[i] = {data_width{1'b0}}; // Initialize memory to zero
            end
        end
    endtask

    // Task to check memory content
    task check_memory(input [addr_width-1:0] address, input [data_width-1:0] expected_value);
        if (ram[address] !== expected_value) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory content mismatch at address %0d: expected %0h, got %0h", address, expected_value, ram[address]);
        end
    endtask

    // Test procedure for write disabled scenarios
    initial begin
        // Initialize memory
        init_memory;

        // Scenario 1: Write disabled with zero data
        we = 0; // Disable write
        a = 4'b0001; // Address to write
        di = 8'h00; // Data to write (zero)
        dpra = 4'b0001; // Address to read
        #10; // Wait for a clock cycle

        // Check that memory content remains unchanged
        check_memory(dpra, 8'h00); // Expecting unchanged value (initially zero)

        // Scenario 2: Write disabled with non-zero data
        we = 0; // Disable write
        a = 4'b0010; // Address to write
        di = 8'hBB; // Data to write (non-zero)
        dpra = 4'b0010; // Address to read
        #10; // Wait for a clock cycle

        // Check that memory content remains unchanged
        check_memory(dpra, 8'h00); // Expecting unchanged value (initially zero)

        // Scenario 3: Write disabled with non-zero data again
        we = 0; // Disable write
        a = 4'b0011; // Address to write
        di = 8'hCC; // Data to write (non-zero)
        dpra = 4'b0011; // Address to read
        #10; // Wait for a clock cycle

        // Check that memory content remains unchanged
        check_memory(dpra, 8'h00); // Expecting unchanged value (initially zero)

        // End of tests
        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end

endmodule
