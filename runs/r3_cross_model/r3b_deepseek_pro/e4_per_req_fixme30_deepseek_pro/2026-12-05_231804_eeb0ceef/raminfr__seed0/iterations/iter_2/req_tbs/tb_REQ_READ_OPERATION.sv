module tb_REQ_READ_OPERATION;

    // DUT parameters
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;

    // Testbench signals
    reg clk;
    reg we;
    reg [ADDR_WIDTH-1:0] a;
    reg [ADDR_WIDTH-1:0] dpra;
    reg [DATA_WIDTH-1:0] di;
    wire [DATA_WIDTH-1:0] dpo;

    // Expected memory model
    reg [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];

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

    // Task to perform a write operation (non-ANSI style for Icarus compatibility)
    task automatic do_write;
        input [ADDR_WIDTH-1:0] waddr;
        input [DATA_WIDTH-1:0] wdata;
        begin
            @(negedge clk);
            we = 1'b1;
            a  = waddr;
            di = wdata;
            @(negedge clk);
            we = 1'b0;
            // Update expected memory
            expected_mem[waddr] = wdata;
        end
    endtask

    // Task to check read output (non-ANSI style for Icarus compatibility)
    task automatic check_read;
        input [ADDR_WIDTH-1:0] raddr;
        input [DATA_WIDTH-1:0] exp_data;
        input [8*40-1:0]       context;
        begin
            dpra = raddr;
            // Allow combinational propagation
            #1;
            if (dpo !== exp_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] %0s - Address %0d: Expected %0h, Got %0h",
                       context, raddr, exp_data, dpo);
            end
        end
    endtask

    // Task to initialize memory to known state
    task automatic init_memory;
        integer i;
        begin
            for (i = 0; i < DEPTH; i = i + 1) begin
                do_write(i[ADDR_WIDTH-1:0], 8'h00);
            end
        end
    endtask

    // Main test sequence
    initial begin
        integer i;
        reg [ADDR_WIDTH-1:0] addr_tmp;
        reg [DATA_WIDTH-1:0] data_tmp;

        // Initialize signals
        clk = 1'b0;
        we  = 1'b0;
        a   = {ADDR_WIDTH{1'b0}};
        dpra = {ADDR_WIDTH{1'b0}};
        di  = {DATA_WIDTH{1'b0}};

        // Initialize expected memory to unknown
        for (i = 0; i < DEPTH; i = i + 1) begin
            expected_mem[i] = {DATA_WIDTH{1'bx}};
        end

        // Wait for initial reset-like state
        repeat(2) @(posedge clk);

        // Initialize all memory to zero
        init_memory();

        // Test 1: read_first_address
        begin
            // Write known data to address 0
            do_write(4'd0, 8'hA5);
            // Read back address 0
            check_read(4'd0, 8'hA5, "read_first_address");
            $display("PASS: read_first_address");
        end

        // Test 2: read_last_address
        begin
            // Write known data to last address (DEPTH-1 = 15)
            do_write(4'd15, 8'h5A);
            // Read back last address
            check_read(4'd15, 8'h5A, "read_last_address");
            $display("PASS: read_last_address");
        end

        // Test 3: read_zero_data
        begin
            // Address 1 was initialized to zero
            check_read(4'd1, 8'h00, "read_zero_data");
            $display("PASS: read_zero_data");
        end

        // Test 4: read_nonzero_data
        begin
            // Write multiple non-zero values to different addresses
            do_write(4'd2, 8'hFF);
            do_write(4'd3, 8'hAA);
            do_write(4'd4, 8'h55);
            do_write(4'd5, 8'h11);

            // Read back and verify each
            check_read(4'd2, 8'hFF, "read_nonzero_data addr2");
            check_read(4'd3, 8'hAA, "read_nonzero_data addr3");
            check_read(4'd4, 8'h55, "read_nonzero_data addr4");
            check_read(4'd5, 8'h11, "read_nonzero_data addr5");
            $display("PASS: read_nonzero_data");
        end

        // Additional corner case: read while write is happening (different addresses)
        begin
            // Setup: write to address 6
            do_write(4'd6, 8'h3C);
            // Now perform a write to address 7 while reading from address 6
            @(negedge clk);
            we  = 1'b1;
            a   = 4'd7;
            di  = 8'hC3;
            dpra = 4'd6;
            // During the write, dpo should still reflect address 6's old value
            #1;
            if (dpo !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_during_write_diff_addr - Expected %0h, Got %0h",
                       8'h3C, dpo);
            end
            @(negedge clk);
            we = 1'b0;
            // Update expected memory for address 7
            expected_mem[7] = 8'hC3;
            // Verify address 6 still reads correctly after the write to 7
            check_read(4'd6, 8'h3C, "read_after_write_diff_addr");
            // Verify address 7 was written correctly
            check_read(4'd7, 8'hC3, "read_newly_written_addr7");
            $display("PASS: read_during_write_different_address");
        end

        // Corner case: read from same address being written
        begin
            // Write to address 8
            do_write(4'd8, 8'hDE);
            // Now write new data to address 8 while reading from it
            @(negedge clk);
            we   = 1'b1;
            a    = 4'd8;
            di   = 8'hED;
            dpra = 4'd8;
            // During write, dpo should show OLD data (asynchronous read from memory before write updates)
            #1;
            if (dpo !== 8'hDE) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] read_during_write_same_addr - Expected old value %0h, Got %0h",
                       8'hDE, dpo);
            end
            @(negedge clk);
            we = 1'b0;
            expected_mem[8] = 8'hED;
            // After write, read should show new data
            check_read(4'd8, 8'hED, "read_after_write_same_addr");
            $display("PASS: read_during_write_same_address");
        end

        // Corner case: continuous availability - change dpra rapidly
        begin
            // Setup multiple addresses with known data
            do_write(4'd9, 8'h01);
            do_write(4'd10, 8'h02);
            do_write(4'd11, 8'h03);
            do_write(4'd12, 8'h04);

            // Rapidly change dpra and verify output tracks
            dpra = 4'd9;
            #1;
            if (dpo !== 8'h01) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] continuous_read_addr9 - Expected 01, Got %0h", dpo);
            end

            dpra = 4'd10;
            #1;
            if (dpo !== 8'h02) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] continuous_read_addr10 - Expected 02, Got %0h", dpo);
            end

            dpra = 4'd11;
            #1;
            if (dpo !== 8'h03) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] continuous_read_addr11 - Expected 03, Got %0h", dpo);
            end

            dpra = 4'd12;
            #1;
            if (dpo !== 8'h04) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] continuous_read_addr12 - Expected 04, Got %0h", dpo);
            end
            $display("PASS: continuous_read_availability");
        end

        // Corner case: read from all addresses after full initialization
        begin
            // Write unique pattern to each address
            for (i = 0; i < DEPTH; i = i + 1) begin
                addr_tmp = i[ADDR_WIDTH-1:0];
                data_tmp = i[DATA_WIDTH-1:0] + 8'h10;
                do_write(addr_tmp, data_tmp);
            end
            // Read and verify all addresses
            for (i = 0; i < DEPTH; i = i + 1) begin
                addr_tmp = i[ADDR_WIDTH-1:0];
                data_tmp = i[DATA_WIDTH-1:0] + 8'h10;
                check_read(addr_tmp, data_tmp, "full_memory_read");
            end
            $display("PASS: full_memory_read_all_addresses");
        end

        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

endmodule
