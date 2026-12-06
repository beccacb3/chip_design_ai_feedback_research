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

    // DUT Instance
    raminfr #(.addr_width(addr_width), .data_width(data_width), .depth(depth)) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Memory to track expected values
    reg [data_width-1:0] mem [0:depth-1];

    // Clock Generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 10 time units clock period
    end

    // Initialize memory with known values
    task init_memory();
        for (int i = 0; i < depth; i++) begin
            mem[i] = {data_width{1'b0}}; // Initialize to zero
        end
    endtask

    // Test Procedure
    initial begin
        // Initialize memory
        init_memory();

        // Test Case 1: Write Disabled with Zero Data
        we = 1; // Enable write
        a = 4'b0001; // Address to write
        di = 8'hAA; // Data to write
        #10; // Wait for a clock cycle
        we = 0; // Disable write
        dpra = 4'b0001; // Address to read
        #10; // Wait for a clock cycle

        // Check that memory content remains unchanged
        if (dpo !== mem[dpra]) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] disabled_zero_data: Expected dpo = %h, got dpo = %h", mem[dpra], dpo);
        end

        // Update expected memory content
        mem[4'b0001] = di;

        // Test Case 2: Write Disabled with Non-Zero Data
        we = 1; // Enable write
        a = 4'b0010; // Address to write
        di = 8'hBB; // Data to write
        #10; // Wait for a clock cycle
        we = 0; // Disable write
        dpra = 4'b0010; // Address to read
        #10; // Wait for a clock cycle

        // Check that memory content remains unchanged
        if (dpo !== mem[dpra]) begin
            $fatal(1, "FAIL: [REQ_WRITE_DISABLED] disabled_nonzero_data: Expected dpo = %h, got dpo = %h", mem[dpra], dpo);
        end

        // End of tests
        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end

endmodule
