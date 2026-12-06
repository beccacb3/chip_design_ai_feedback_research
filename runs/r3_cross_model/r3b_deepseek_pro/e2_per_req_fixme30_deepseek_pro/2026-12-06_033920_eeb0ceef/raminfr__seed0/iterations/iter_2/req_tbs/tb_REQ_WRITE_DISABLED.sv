module tb_REQ_WRITE_DISABLED;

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

    // Clock generation
    always #5 clk = ~clk;

    // Task to initialize memory to a known pattern via legal writes
    task automatic init_memory;
        integer i;
        begin
            // Initialize expected memory to known values
            for (i = 0; i < DEPTH; i++) begin
                expected_mem[i] = 8'h00;
            end
            // Write known values to all addresses with we=1
            we = 1'b1;
            for (i = 0; i < DEPTH; i++) begin
                a = i[ADDR_WIDTH-1:0];
                di = 8'hA0 + i[7:0];
                expected_mem[i] = di;
                @(posedge clk);
            end
            we = 1'b0;
            // Wait one full cycle after last write for stability
            @(posedge clk);
        end
    endtask

    // Task to check read data against expected memory
    task automatic check_read(input logic [ADDR_WIDTH-1:0] addr);
        logic [DATA_WIDTH-1:0] expected_val;
        begin
            dpra = addr;
            expected_val = expected_mem[addr];
            // Allow combinational read to settle
            #1;
            if (dpo !== expected_val) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read mismatch at address %0d. Expected %h, got %h",
                       addr, expected_val, dpo);
            end
        end
    endtask

    // Task to verify a write with we=0 does not change memory
    task automatic test_write_disabled(
        input logic [ADDR_WIDTH-1:0] write_addr,
        input logic [DATA_WIDTH-1:0] write_data,
        input logic [ADDR_WIDTH-1:0] read_addr
    );
        logic [DATA_WIDTH-1:0] pre_val_write_addr;
        logic [DATA_WIDTH-1:0] pre_val_read_addr;
        begin
            // Capture values before attempted write
            dpra = write_addr;
            #1;
            pre_val_write_addr = dpo;

            dpra = read_addr;
            #1;
            pre_val_read_addr = dpo;

            // Attempt write with we=0
            we = 1'b0;
            a = write_addr;
            di = write_data;
            @(posedge clk);

            // Check that memory at write_addr is unchanged
            dpra = write_addr;
            #1;
            if (dpo !== pre_val_write_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory at write address %0d changed when we=0. Expected %h, got %h",
                       write_addr, pre_val_write_addr, dpo);
            end

            // Check that memory at read_addr is unchanged
            dpra = read_addr;
            #1;
            if (dpo !== pre_val_read_addr) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Memory at read address %0d changed when we=0. Expected %h, got %h",
                       read_addr, pre_val_read_addr, dpo);
            end

            // Verify expected_mem model consistency
            if (dpo !== expected_mem[read_addr]) begin
                $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Expected model mismatch at read address %0d. Expected %h, got %h",
                       read_addr, expected_mem[read_addr], dpo);
            end
        end
    endtask

    // Main test sequence
    initial begin
        integer addr;
        logic [ADDR_WIDTH-1:0] tmp_addr;

        // Initialize signals
        clk = 1'b0;
        we = 1'b0;
        a = '0;
        dpra = '0;
        di = '0;

        // Initialize memory with known pattern via legal writes
        init_memory();

        // Verify all addresses were written correctly
        $display("Test: verify_initialization");
        for (addr = 0; addr < DEPTH; addr++) begin
            check_read(addr[ADDR_WIDTH-1:0]);
        end

        // Scenario: disabled_zero_data
        // Attempt to write zero data with we=0 to various addresses
        $display("Test: disabled_zero_data");
        for (addr = 0; addr < DEPTH; addr++) begin
            tmp_addr = addr[ADDR_WIDTH-1:0] + 4'd1;
            test_write_disabled(addr[ADDR_WIDTH-1:0], 8'h00, tmp_addr);
        end

        // Scenario: disabled_nonzero_data
        // Attempt to write non-zero data with we=0 to various addresses
        $display("Test: disabled_nonzero_data");
        for (addr = 0; addr < DEPTH; addr++) begin
            tmp_addr = addr[ADDR_WIDTH-1:0] + 4'd2;
            test_write_disabled(addr[ADDR_WIDTH-1:0], 8'hFF, tmp_addr);
        end

        // Additional corner: write to same address as read with we=0
        $display("Test: disabled_same_addr");
        test_write_disabled(4'h5, 8'hAA, 4'h5);

        // Additional corner: all addresses with alternating patterns
        $display("Test: disabled_all_patterns");
        for (addr = 0; addr < DEPTH; addr++) begin
            test_write_disabled(addr[ADDR_WIDTH-1:0], ~expected_mem[addr], addr[ADDR_WIDTH-1:0]);
        end

        // Final verification: read all addresses to ensure no corruption
        $display("Test: final_verification");
        for (addr = 0; addr < DEPTH; addr++) begin
            check_read(addr[ADDR_WIDTH-1:0]);
        end

        $display("PASS: [REQ_WRITE_DISABLED]");
        $finish;
    end

endmodule
