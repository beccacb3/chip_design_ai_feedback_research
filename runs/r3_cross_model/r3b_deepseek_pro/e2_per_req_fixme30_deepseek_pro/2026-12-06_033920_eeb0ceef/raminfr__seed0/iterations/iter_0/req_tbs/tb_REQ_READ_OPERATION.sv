module tb_REQ_READ_OPERATION;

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
    logic [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];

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

    // Task to write data to a specific address
    task automatic write_mem(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a  = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        expected_mem[addr] = data;
    endtask

    // Task to check read data at a specific address
    task automatic check_read(input logic [ADDR_WIDTH-1:0] addr, input string scenario);
        logic [DATA_WIDTH-1:0] expected_data;
        dpra = addr;
        // Allow combinational read to settle
        #1;
        expected_data = expected_mem[addr];
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Address %0d: Expected %0h, Got %0h",
                   scenario, addr, expected_data, dpo);
        end
    endtask

    // Task to initialize memory with known values
    task automatic init_memory();
        integer i;
        // Write known patterns to all addresses
        for (i = 0; i < DEPTH; i++) begin
            write_mem(i[ADDR_WIDTH-1:0], i[DATA_WIDTH-1:0] + 8'hA5);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        clk = 0;
        we  = 1'b0;
        a   = '0;
        dpra = '0;
        di  = '0;

        // Initialize expected memory to unknown
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 'x;
        end

        // Wait for reset/initialization
        repeat(2) @(negedge clk);

        // Initialize memory with known values
        init_memory();

        // Test scenario: read_first_address
        check_read('0, "read_first_address");

        // Test scenario: read_last_address
        check_read(DEPTH-1, "read_last_address");

        // Test scenario: read_zero_data
        // Write zero to address 5
        write_mem(5, 8'h00);
        check_read(5, "read_zero_data");

        // Test scenario: read_nonzero_data
        // Write non-zero pattern to address 10
        write_mem(10, 8'hFF);
        check_read(10, "read_nonzero_data");

        // Additional corner case: read after multiple writes to same address
        write_mem(3, 8'h12);
        write_mem(3, 8'h34);
        check_read(3, "read_after_multiple_writes");

        // Additional corner case: read while write is happening (different addresses)
        @(negedge clk);
        we = 1'b1;
        a  = 7;
        di = 8'hAB;
        dpra = 2; // Read from different address
        @(negedge clk);
        we = 1'b0;
        expected_mem[7] = 8'hAB;
        #1;
        if (dpo !== expected_mem[2]) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] read_during_write_diff_addr - Address 2: Expected %0h, Got %0h",
                   expected_mem[2], dpo);
        end

        // Additional corner case: read from address that was never written
        // Address 15 was written during init, but let's check address 14 which was also written
        // Actually, all addresses were written during init. Let's check a specific one.
        check_read(14, "read_previously_written_addr");

        // Verify continuous availability: change dpra and check output updates
        for (int i = 0; i < DEPTH; i++) begin
            dpra = i[ADDR_WIDTH-1:0];
            #1;
            if (dpo !== expected_mem[i]) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] continuous_read - Address %0d: Expected %0h, Got %0h",
                       i, expected_mem[i], dpo);
            end
        end

        // All checks passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
