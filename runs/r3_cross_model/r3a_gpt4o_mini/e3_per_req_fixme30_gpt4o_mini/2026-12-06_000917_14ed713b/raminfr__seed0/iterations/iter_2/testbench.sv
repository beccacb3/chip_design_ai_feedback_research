`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;

    // Parameters for the DUT
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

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

    // Task to perform write operation and check
    task write_and_check(input [addr_width-1:0] addr, input [data_width-1:0] data);
        begin
            // Write data
            we = 1;
            a = addr;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write

            // Set read address to the same as write
            dpra = addr; 
            @(posedge clk); // Wait for next clock edge to sample output

            // Check if data is written correctly
            if (dpo !== data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Data mismatch at address %0h: expected %0h, got %0h", addr, data, dpo); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Initialize memory by writing known values to all addresses
        for (int i = 0; i < depth; i++) begin
            write_and_check(i[addr_width-1:0], 8'h00); // Initialize with zero
        end

        // Test cases
        // Write to first address
        write_and_check(4'b0000, 8'hAA); // Write non-zero data
        // Write to last address
        write_and_check(4'b1111, 8'hBB); // Write non-zero data
        // Write zero data
        write_and_check(4'b0010, 8'h00); // Write zero data
        // Write non-zero data again
        write_and_check(4'b0011, 8'hCC); // Write non-zero data

        // If all checks pass
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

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

    // Task to write data to RAM
    task write_data(input [addr_width-1:0] address, input [data_width-1:0] data);
        begin
            we = 1;
            a = address;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
            #1; // Wait for a small time to ensure write completion
        end
    endtask

    // Task to read data from RAM
    task read_data(input [addr_width-1:0] address, input [data_width-1:0] expected_data);
        begin
            dpra = address;
            #1; // Wait for a small time to allow dpo to settle
            if (dpo !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch at address %0d: expected %0h, got %0h", address, expected_data, dpo); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Write some data to RAM
        write_data(4'd0, 8'hAA); // Write 0xAA to address 0
        write_data(4'd1, 8'hBB); // Write 0xBB to address 1
        write_data(4'd2, 8'hCC); // Write 0xCC to address 2
        write_data(4'd15, 8'hFF); // Write 0xFF to address 15

        // Ensure write completion before reading
        @(posedge clk); // Wait for the next clock edge

        // Read back data and check
        read_data(4'd0, 8'hAA); // Read from address 0
        read_data(4'd1, 8'hBB); // Read from address 1
        read_data(4'd2, 8'hCC); // Read from address 2
        read_data(4'd15, 8'hFF); // Read from address 15

        // Read from an address that has not been written to (should be uninitialized)
        read_data(4'd3, 8'h00); // Read from address 3 (expecting 0)

        // Read from the last address
        read_data(4'd15, 8'hFF); // Read from address 15 again

        // If all checks pass
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_WRITE_INDEPENDENCE =====
module tb_REQ_READ_WRITE_INDEPENDENCE;
    reg __req_done = 1'b0;

    // Parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT Signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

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

    // Task to write data to RAM
    task write_data(input [addr_width-1:0] addr, input [data_width-1:0] data);
        begin
            we = 1; // Enable write
            a = addr;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
        end
    endtask

    // Task to read data from RAM
    task read_data(input [addr_width-1:0] addr, output [data_width-1:0] data_out);
        begin
            dpra = addr;
            data_out = dpo; // Read data asynchronously
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Test Case 1: Write first, then read last
        write_data(4'b0001, 8'hAA); // Write 0xAA to address 1
        #10; // Wait for sufficient time to ensure write has settled
        read_data(4'b0001, di); // Read from address 1
        if (dpo !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected 0xAA at address 1, got %h", dpo); end
        end

        // Test Case 2: Write last, then read first
        write_data(4'b0000, 8'hBB); // Write 0xBB to address 0
        #10; // Wait for sufficient time to ensure write has settled
        read_data(4'b0000, di); // Read from address 0
        if (dpo !== 8'hBB) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Expected 0xBB at address 0, got %h", dpo); end
        end

        // If all checks pass
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DISABLED =====
module tb_REQ_WRITE_DISABLED;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] disabled_zero_data: Expected dpo = %h, got dpo = %h", mem[dpra], dpo); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] disabled_nonzero_data: Expected dpo = %h, got dpo = %h", mem[dpra], dpo); end
        end

        // End of tests
        $display("PASS: [REQ_WRITE_DISABLED]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_ADDRESS_CHANGE =====
module tb_REQ_READ_ADDRESS_CHANGE;
    reg __req_done = 1'b0;

    // Parameters
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;

    // DUT Signals
    reg clk;
    reg we;
    reg [addr_width-1:0] a;
    reg [addr_width-1:0] dpra;
    reg [data_width-1:0] di;
    wire [data_width-1:0] dpo;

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

    // Task to write data to RAM
    task write_data(input [addr_width-1:0] address, input [data_width-1:0] data);
        begin
            we = 1;
            a = address;
            di = data;
            @(posedge clk); // Wait for clock edge
            we = 0; // Disable write
        end
    endtask

    // Task to check read data
    task check_read(input [addr_width-1:0] address, input [data_width-1:0] expected_data);
        begin
            dpra = address; // Set read address
            #5; // Allow dpo to settle
            if (dpo !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Read data mismatch at address %0h: expected %0h, got %0h", address, expected_data, dpo); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;

        // Write data to different addresses
        write_data(4'b0000, 8'hAA); // Write 0xAA to address 0
        write_data(4'b1111, 8'hBB); // Write 0xBB to address 15

        // Read from the first address before clock edge
        check_read(4'b0000, 8'hAA); // Expect 0xAA from address 0

        // Change read address to last address before clock edge
        check_read(4'b1111, 8'hBB); // Expect 0xBB from address 15

        // Change read address to first address after clock edge
        @(posedge clk); // Wait for clock edge
        check_read(4'b0000, 8'hAA); // Expect 0xAA from address 0

        // Change read address to last address after clock edge
        check_read(4'b1111, 8'hBB); // Expect 0xBB from address 15

        // All checks passed
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module raminfr_combined_tb;
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_READ_WRITE_INDEPENDENCE u_REQ_READ_WRITE_INDEPENDENCE();
    tb_REQ_WRITE_DISABLED u_REQ_WRITE_DISABLED();
    tb_REQ_READ_ADDRESS_CHANGE u_REQ_READ_ADDRESS_CHANGE();

    initial begin
        wait (u_REQ_WRITE_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_READ_WRITE_INDEPENDENCE.__req_done && u_REQ_WRITE_DISABLED.__req_done && u_REQ_READ_ADDRESS_CHANGE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
