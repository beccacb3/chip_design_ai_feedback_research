module tb_REQ_READ_ADDRESS_CHANGE;
    // DUT parameters
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;

    // Testbench signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    wire  [DATA_WIDTH-1:0] dpo;

    // Expected memory model
    logic [DATA_WIDTH-1:0] mem_model [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );

    // Task to initialize memory model
    task automatic init_mem_model();
        for (int i = 0; i < DEPTH; i++) begin
            mem_model[i] = 8'h00;
        end
    endtask

    // Task to perform a write operation
    task automatic do_write(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a  = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        mem_model[addr] = data;
    endtask

    // Task to check read output asynchronously
    task automatic check_read(input logic [ADDR_WIDTH-1:0] read_addr, input string scenario);
        logic [DATA_WIDTH-1:0] expected;
        dpra = read_addr;
        // Allow a small propagation delay for combinational read
        #1;
        expected = mem_model[read_addr];
        if (dpo !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Scenario %s: dpra=%0d, expected=%h, got=%h",
                   scenario, read_addr, expected, dpo);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        we  = 1'b0;
        a   = '0;
        dpra = '0;
        di  = '0;
        init_mem_model();

        // Wait for initial stabilization
        #10;

        // Write known data to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            do_write(i[ADDR_WIDTH-1:0], i[DATA_WIDTH-1:0] ^ 8'hAA);
        end

        // Test scenarios
        // Scenario: read_first_clock_low
        // Read address 0 while clock is low
        clk = 1'b0;
        #1;
        check_read(4'd0, "read_first_clock_low");

        // Scenario: read_last_clock_low
        // Read address 15 while clock is low
        clk = 1'b0;
        #1;
        check_read(4'd15, "read_last_clock_low");

        // Scenario: read_first_clock_high
        // Read address 0 while clock is high
        clk = 1'b1;
        #1;
        check_read(4'd0, "read_first_clock_high");

        // Scenario: read_last_clock_high
        // Read address 15 while clock is high
        clk = 1'b1;
        #1;
        check_read(4'd15, "read_last_clock_high");

        // Additional checks: change dpra multiple times without clock edge
        clk = 1'b0;
        #1;
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0], $sformatf("dynamic_change_%0d", i));
        end

        // Check that read output updates immediately when dpra changes
        clk = 1'b1;
        #1;
        dpra = 4'd5;
        #1;
        if (dpo !== mem_model[5]) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Immediate update check: dpra=5, expected=%h, got=%h",
                   mem_model[5], dpo);
        end
        dpra = 4'd10;
        #1;
        if (dpo !== mem_model[10]) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Immediate update check: dpra=10, expected=%h, got=%h",
                   mem_model[10], dpo);
        end

        // Verify that read is independent of write enable
        we = 1'b1;
        a  = 4'd3;
        di = 8'hFF;
        dpra = 4'd7;
        #1;
        if (dpo !== mem_model[7]) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Read independent of we: dpra=7, expected=%h, got=%h",
                   mem_model[7], dpo);
        end

        // All checks passed
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end

endmodule
