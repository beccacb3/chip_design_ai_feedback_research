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
        expected = mem_model[read_addr];
        // Allow a small propagation delay for combinational read
        #1;
        if (dpo !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Scenario %s: dpra=%0d, expected dpo=0x%0h, got 0x%0h",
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
            do_write(i[ADDR_WIDTH-1:0], i[DATA_WIDTH-1:0] + 8'hA5);
        end

        // Scenario: read_first_clock_low
        // Change dpra while clk is low and verify immediate output change
        @(negedge clk);
        dpra = 4'd3;
        check_read(4'd3, "read_first_clock_low");
        dpra = 4'd7;
        check_read(4'd7, "read_first_clock_low");
        dpra = 4'd15;
        check_read(4'd15, "read_first_clock_low");

        // Scenario: read_last_clock_low
        // Change dpra at the end of clk low period, verify before rising edge
        @(negedge clk);
        dpra = 4'd0;
        check_read(4'd0, "read_last_clock_low");
        dpra = 4'd12;
        check_read(4'd12, "read_last_clock_low");
        dpra = 4'd5;
        check_read(4'd5, "read_last_clock_low");

        // Scenario: read_first_clock_high
        // Change dpra while clk is high and verify immediate output change
        @(posedge clk);
        #1; // Ensure we are well into the high phase
        dpra = 4'd2;
        check_read(4'd2, "read_first_clock_high");
        dpra = 4'd9;
        check_read(4'd9, "read_first_clock_high");
        dpra = 4'd14;
        check_read(4'd14, "read_first_clock_high");

        // Scenario: read_last_clock_high
        // Change dpra at the end of clk high period, verify before falling edge
        @(posedge clk);
        #8; // Near the end of high phase (period is 10, so 8ns into high phase)
        dpra = 4'd1;
        check_read(4'd1, "read_last_clock_high");
        dpra = 4'd10;
        check_read(4'd10, "read_last_clock_high");
        dpra = 4'd6;
        check_read(4'd6, "read_last_clock_high");

        // Additional corner: rapid dpra changes during both clock phases
        @(negedge clk);
        dpra = 4'd4;
        check_read(4'd4, "rapid_change_low");
        dpra = 4'd8;
        check_read(4'd8, "rapid_change_low");
        dpra = 4'd11;
        check_read(4'd11, "rapid_change_low");

        @(posedge clk);
        #2;
        dpra = 4'd13;
        check_read(4'd13, "rapid_change_high");
        dpra = 4'd0;
        check_read(4'd0, "rapid_change_high");
        dpra = 4'd15;
        check_read(4'd15, "rapid_change_high");

        // Verify that write operations do not affect read output incorrectly
        @(negedge clk);
        dpra = 4'd5;
        check_read(4'd5, "pre_write_check");
        do_write(4'd3, 8'hFF);
        // After write, dpra=5 should still reflect old value
        check_read(4'd5, "post_write_check");
        // Now check the written address
        dpra = 4'd3;
        check_read(4'd3, "post_write_check_written_addr");

        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end

endmodule
