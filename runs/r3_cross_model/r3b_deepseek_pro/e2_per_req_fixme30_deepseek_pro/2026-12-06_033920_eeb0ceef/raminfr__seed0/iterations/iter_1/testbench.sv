`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s - Address %0d: Expected %0h, Got %0h",
                   scenario, addr, expected_data, dpo); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read_during_write_diff_addr - Address 2: Expected %0h, Got %0h",
                   expected_mem[2], dpo); end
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] continuous_read - Address %0d: Expected %0h, Got %0h",
                       i, expected_mem[i], dpo); end
            end
        end

        // All checks passed
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_WRITE_INDEPENDENCE =====
module tb_REQ_READ_WRITE_INDEPENDENCE;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d. Expected %0h, got %0h",
                   read_addr, expected_data, dpo); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous read/write mismatch. Read addr %0d, expected %0h, got %0h",
                   read_addr, expected_mem[read_addr], dpo); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read not independent of 'we'. Expected %0h, got %0h",
                   expected_mem[4'd3], dpo); end
        end
        @(negedge clk);
        we = 1'b0;
        expected_mem[4'd4] = 8'hFF;

        // Verify read independence from clock: change dpra without clock edge
        $display("Test: read independence from clock");
        dpra = 4'd4;
        #1;
        if (dpo !== expected_mem[4'd4]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read not independent of clock. Expected %0h, got %0h",
                   expected_mem[4'd4], dpo); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write to same address mismatch. Expected old data %0h, got %0h",
                   expected_mem[4'd5], dpo); end
        end
        @(negedge clk);
        we = 1'b0;
        expected_mem[4'd5] = 8'hAB;
        // Now read should show new data
        #1;
        if (dpo !== expected_mem[4'd5]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read after write to same address mismatch. Expected %0h, got %0h",
                   expected_mem[4'd5], dpo); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_ADDRESS_CHANGE =====
module tb_REQ_READ_ADDRESS_CHANGE;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Scenario %s: dpra=%0d, expected dpo=0x%0h, got 0x%0h",
                   scenario, read_addr, expected, dpo); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module raminfr_combined_tb;
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_READ_WRITE_INDEPENDENCE u_REQ_READ_WRITE_INDEPENDENCE();
    tb_REQ_READ_ADDRESS_CHANGE u_REQ_READ_ADDRESS_CHANGE();

    initial begin
        wait (u_REQ_READ_OPERATION.__req_done && u_REQ_READ_WRITE_INDEPENDENCE.__req_done && u_REQ_READ_ADDRESS_CHANGE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
