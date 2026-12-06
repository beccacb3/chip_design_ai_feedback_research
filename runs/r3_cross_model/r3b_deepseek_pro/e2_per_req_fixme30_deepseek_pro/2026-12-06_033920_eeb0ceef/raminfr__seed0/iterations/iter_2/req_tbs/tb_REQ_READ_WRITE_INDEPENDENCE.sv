module tb_REQ_READ_WRITE_INDEPENDENCE;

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

    // Task to initialize expected memory and DUT memory via writes
    task automatic init_memory();
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 8'h00;
            // Write zero to every address so DUT memory is defined
            @(negedge clk);
            we = 1'b1;
            a  = i[ADDR_WIDTH-1:0];
            di = 8'h00;
            @(negedge clk);
            we = 1'b0;
        end
    endtask

    // Task to perform a write operation and update expected memory
    task automatic do_write(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1'b1;
        a  = addr;
        di = data;
        @(negedge clk);
        we = 1'b0;
        expected_mem[addr] = data;
    endtask

    // Task to check read output against expected memory
    task automatic check_read(input logic [ADDR_WIDTH-1:0] read_addr);
        logic [DATA_WIDTH-1:0] expected_data;
        dpra = read_addr;
        #1; // Allow combinational read to settle
        expected_data = expected_mem[read_addr];
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d. Expected %0h, got %0h",
                   read_addr, expected_data, dpo);
        end
    endtask

    // Task to perform simultaneous write and read at different addresses
    task automatic simultaneous_write_read(
        input logic [ADDR_WIDTH-1:0] write_addr,
        input logic [DATA_WIDTH-1:0] write_data,
        input logic [ADDR_WIDTH-1:0] read_addr
    );
        @(negedge clk);
        we   = 1'b1;
        a    = write_addr;
        di   = write_data;
        dpra = read_addr;
        @(negedge clk);
        we = 1'b0;
        expected_mem[write_addr] = write_data;
        // Check read output after write completes
        #1;
        if (dpo !== expected_mem[read_addr]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write mismatch. Read addr %0d, expected %0h, got %0h",
                   read_addr, expected_mem[read_addr], dpo);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk  = 1'b0;
        we   = 1'b0;
        a    = '0;
        dpra = '0;
        di   = '0;

        // Initialize all memory locations to known values via legal writes
        init_memory();

        // Wait for stabilization
        repeat(2) @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: write_first_read_last
        // Write to address 0, then read from address 0
        // ------------------------------------------------------------
        $display("Test: write_first_read_last");
        do_write(4'd0, 8'hA5);
        check_read(4'd0);

        // ------------------------------------------------------------
        // Scenario: write_last_read_first
        // Write to address 1, then read from address 0 (previously written)
        // ------------------------------------------------------------
        $display("Test: write_last_read_first");
        do_write(4'd1, 8'h5A);
        check_read(4'd0);

        // ------------------------------------------------------------
        // Additional independence checks
        // ------------------------------------------------------------

        // Write to address 2, simultaneously read from address 1
        $display("Test: simultaneous write to addr2, read from addr1");
        simultaneous_write_read(4'd2, 8'h3C, 4'd1);

        // Write to address 3, simultaneously read from address 2
        $display("Test: simultaneous write to addr3, read from addr2");
        simultaneous_write_read(4'd3, 8'hC3, 4'd2);

        // Read from address 3 without clock edge (combinational read)
        $display("Test: combinational read from addr3");
        check_read(4'd3);

        // Verify read independence from 'we' signal
        $display("Test: read independence from 'we'");
        @(negedge clk);
        we   = 1'b1;
        a    = 4'd4;
        di   = 8'hFF;
        dpra = 4'd3; // Read from previously written address
        #1;
        // During write, read should still reflect old data at dpra
        if (dpo !== expected_mem[4'd3]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read not independent of 'we'. Expected %0h, got %0h",
                   expected_mem[4'd3], dpo);
        end
        @(negedge clk);
        we = 1'b0;
        expected_mem[4'd4] = 8'hFF;

        // Verify read independence from clock: change dpra without clock edge
        $display("Test: read independence from clock");
        dpra = 4'd4;
        #1;
        if (dpo !== expected_mem[4'd4]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read not independent of clock. Expected %0h, got %0h",
                   expected_mem[4'd4], dpo);
        end

        // Corner case: read from address that was just written in same cycle
        // First ensure address 5 has a known value
        $display("Test: read from address being written (same address)");
        do_write(4'd5, 8'h11); // Initialize address 5 with known data
        @(negedge clk);
        we   = 1'b1;
        a    = 4'd5;
        di   = 8'hAB;
        dpra = 4'd5; // Read from same address being written
        #1;
        // Read should show old data (before write takes effect)
        if (dpo !== expected_mem[4'd5]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write to same address mismatch. Expected old data %0h, got %0h",
                   expected_mem[4'd5], dpo);
        end
        @(negedge clk);
        we = 1'b0;
        expected_mem[4'd5] = 8'hAB;
        // Now read should show new data
        #1;
        if (dpo !== expected_mem[4'd5]) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read after write to same address mismatch. Expected %0h, got %0h",
                   expected_mem[4'd5], dpo);
        end

        // Corner case: maximum address values
        $display("Test: max address values");
        do_write(4'd15, 8'h7E);
        check_read(4'd15);

        // Corner case: write with we=0 should not change memory
        $display("Test: write disabled (we=0)");
        @(negedge clk);
        we = 1'b0;
        a  = 4'd15;
        di = 8'h81; // Attempt to overwrite
        @(negedge clk);
        // expected_mem should remain unchanged
        check_read(4'd15);

        // All tests passed
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end

endmodule
