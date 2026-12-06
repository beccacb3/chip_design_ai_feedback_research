`timescale 1ns / 1ps

module tb_raminfr;

    // DUT parameters (matching defaults)
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH      = 16;

    // Testbench signals
    logic                        clk;
    logic                        we;
    logic [ADDR_WIDTH-1:0]       a;
    logic [ADDR_WIDTH-1:0]       dpra;
    logic [DATA_WIDTH-1:0]       di;
    wire  [DATA_WIDTH-1:0]       dpo;

    // Reference model (expected memory contents)
    logic [DATA_WIDTH-1:0]       ref_mem [0:DEPTH-1];

    // Clock generation
    always #5 clk = ~clk;  // 100 MHz clock

    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk  (clk),
        .we   (we),
        .a    (a),
        .dpra (dpra),
        .di   (di),
        .dpo  (dpo)
    );

    // ------------------------------------------------------------
    // Helper tasks
    // ------------------------------------------------------------

    // Initialize reference memory to known pattern
    task automatic init_mem();
        for (int i = 0; i < DEPTH; i++) begin
            ref_mem[i] = 8'h00;
        end
    endtask

    // Perform a write operation (stimulus + reference update)
    task automatic do_write(input [ADDR_WIDTH-1:0] addr,
                            input [DATA_WIDTH-1:0] data);
        @(negedge clk);   // drive away from posedge
        we  = 1'b1;
        a   = addr;
        di  = data;
        @(negedge clk);   // wait one full cycle
        we  = 1'b0;
        // Update reference model after the posedge where we=1
        ref_mem[addr] = data;
    endtask

    // Check that dpo matches reference for a given read address
    task automatic check_read(input [ADDR_WIDTH-1:0] raddr);
        logic [DATA_WIDTH-1:0] expected;
        // Allow combinational read to settle
        #1;
        dpra = raddr;
        #1;  // small delay for propagation
        expected = ref_mem[raddr];
        if (dpo !== expected) begin
            $fatal(1, "FAIL: Read mismatch at addr %0d. Expected %h, got %h",
                   raddr, expected, dpo);
        end
    endtask

    // Write and immediately check that the write address is updated
    // and that reading the same address returns the new data.
    task automatic test_write_read_same_addr(input [ADDR_WIDTH-1:0] addr,
                                             input [DATA_WIDTH-1:0] data);
        do_write(addr, data);
        check_read(addr);
    endtask

    // ------------------------------------------------------------
    // Main test sequence
    // ------------------------------------------------------------
    initial begin
        // Initialize
        clk  = 1'b0;
        we   = 1'b0;
        a    = '0;
        dpra = '0;
        di   = '0;
        init_mem();

        // Wait a few cycles for initialization
        repeat(2) @(posedge clk);

        $display("=== Test 1: Reset / initial state check ===");
        // After reset, all locations should read as 0 (since we initialized ref to 0)
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i);
        end

        $display("=== Test 2: Basic write and read back ===");
        // Write unique values to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            test_write_read_same_addr(i, 8'(i * 3 + 1));
        end

        $display("=== Test 3: Read after multiple writes (no overwrite) ===");
        // Verify all locations still hold correct values
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i);
        end

        $display("=== Test 4: Overwrite same address multiple times ===");
        // Write to address 5 several times, check only last value persists
        test_write_read_same_addr(5, 8'hAA);
        test_write_read_same_addr(5, 8'h55);
        test_write_read_same_addr(5, 8'hFF);
        // Ensure other addresses unchanged
        check_read(4);
        check_read(6);

        $display("=== Test 5: Write enable = 0 does not modify memory ===");
        // Capture current state of address 7
        @(negedge clk);
        we  = 1'b0;
        a   = 7;
        di  = 8'h12;  // attempt to write
        @(negedge clk);
        // Reference should remain unchanged
        check_read(7);

        $display("=== Test 6: Simultaneous read and write to different addresses ===");
        // Write to address 3 while reading from address 8
        @(negedge clk);
        we   = 1'b1;
        a    = 3;
        di   = 8'h3C;
        dpra = 8;   // read address
        @(negedge clk);
        we   = 1'b0;
        // Update reference (write happened)
        ref_mem[3] = 8'h3C;
        // Check read value was correct during the write cycle
        // (combinational read should reflect old value of addr 8)
        // We check after the edge to avoid races; the read is continuous.
        check_read(8);
        check_read(3);

        $display("=== Test 7: Write to same address as read (read-during-write) ===");
        // Write to address 10 while dpra also points to 10
        // The read output should show the OLD data (since write is synchronous)
        @(negedge clk);
        we   = 1'b1;
        a    = 10;
        di   = 8'hDE;
        dpra = 10;
        @(negedge clk);
        we   = 1'b0;
        // After the edge, the write has taken effect; read should now show new data
        ref_mem[10] = 8'hDE;
        check_read(10);

        $display("=== Test 8: Corner cases - address boundaries ===");
        // Test min address (0) and max address (DEPTH-1)
        test_write_read_same_addr(0, 8'h01);
        test_write_read_same_addr(DEPTH-1, 8'hFE);

        $display("=== Test 9: Data patterns ===");
        // Walking ones, walking zeros, all ones, all zeros
        test_write_read_same_addr(2, 8'h00);
        test_write_read_same_addr(2, 8'hFF);
        test_write_read_same_addr(2, 8'h55);
        test_write_read_same_addr(2, 8'hAA);

        // Walking one across data bits
        for (int bit_idx = 0; bit_idx < DATA_WIDTH; bit_idx++) begin
            test_write_read_same_addr(2, 8'(1 << bit_idx));
        end

        $display("=== Test 10: Back-to-back writes ===");
        @(negedge clk);
        we = 1'b1;
        a  = 12;
        di = 8'h11;
        @(posedge clk);  // first write
        a  = 13;
        di = 8'h22;
        @(posedge clk);  // second write
        we = 1'b0;
        ref_mem[12] = 8'h11;
        ref_mem[13] = 8'h22;
        check_read(12);
        check_read(13);

        $display("=== Test 11: Read stability while write enable toggles ===");
        // Hold dpra constant, toggle we and a/di, ensure dpo stable
        dpra = 4;
        #2;
        // Capture expected value
        if (dpo !== ref_mem[4]) begin
            $fatal(1, "FAIL: Read stability pre-check failed. Expected %h, got %h",
                   ref_mem[4], dpo);
        end
        @(negedge clk);
        we = 1'b1;
        a  = 0;   // write somewhere else
        di = 8'h99;
        @(negedge clk);
        we = 1'b0;
        ref_mem[0] = 8'h99;
        #2;
        if (dpo !== ref_mem[4]) begin
            $fatal(1, "FAIL: Read stability during write to different addr failed. Expected %h, got %h",
                   ref_mem[4], dpo);
        end

        $display("=== Test 12: All addresses read after random writes ===");
        // Final comprehensive check
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i);
        end

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
