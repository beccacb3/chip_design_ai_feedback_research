module tb_REQ_READ;
    // Parameters matching DUT defaults
    localparam W = 8;
    localparam DP = 4;
    localparam WR_FAST = 1;
    localparam RD_FAST = 1;
    localparam FULL_DP = DP;
    localparam EMPTY_DP = 0;
    localparam AW = 2;
    
    // DUT signals
    reg wr_clk, wr_reset_n, wr_en;
    reg [W-1:0] wr_data;
    wire full, afull;
    reg rd_clk, rd_reset_n, rd_en;
    wire empty, aempty;
    wire [W-1:0] rd_data;
    
    // Testbench control
    integer i;
    reg [W-1:0] expected_data;
    reg [W-1:0] mem_model [0:DP-1];
    integer wr_ptr_model, rd_ptr_model;
    integer fifo_count;
    
    // Clock generation
    initial wr_clk = 0;
    always #5 wr_clk = ~wr_clk;
    
    initial rd_clk = 0;
    always #7 rd_clk = ~rd_clk;
    
    // DUT instantiation
    async_fifo #(
        .W(W),
        .DP(DP),
        .WR_FAST(WR_FAST),
        .RD_FAST(RD_FAST),
        .FULL_DP(FULL_DP),
        .EMPTY_DP(EMPTY_DP)
    ) dut (
        .wr_clk(wr_clk),
        .wr_reset_n(wr_reset_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .afull(afull),
        .rd_clk(rd_clk),
        .rd_reset_n(rd_reset_n),
        .rd_en(rd_en),
        .empty(empty),
        .aempty(aempty),
        .rd_data(rd_data)
    );
    
    // Task: Reset FIFO
    task reset_fifo;
        begin
            wr_reset_n = 0;
            rd_reset_n = 0;
            wr_en = 0;
            rd_en = 0;
            wr_data = 0;
            wr_ptr_model = 0;
            rd_ptr_model = 0;
            fifo_count = 0;
            repeat (2) @(posedge wr_clk);
            repeat (2) @(posedge rd_clk);
            wr_reset_n = 1;
            rd_reset_n = 1;
            // Wait for reset to propagate through synchronizers
            repeat (4) @(posedge wr_clk);
            repeat (4) @(posedge rd_clk);
        end
    endtask
    
    // Task: Wait for FIFO to not be empty (with timeout)
    task wait_not_empty;
        integer timeout;
        begin
            timeout = 0;
            while (empty && timeout < 100) begin
                @(posedge rd_clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_READ] Timeout waiting for FIFO to not be empty");
            end
        end
    endtask
    
    // Task: Wait for FIFO to be empty (with timeout)
    task wait_empty;
        integer timeout;
        begin
            timeout = 0;
            while (!empty && timeout < 100) begin
                @(posedge rd_clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_READ] Timeout waiting for FIFO to be empty");
            end
        end
    endtask
    
    // Task: Write data to FIFO
    task write_fifo;
        input [W-1:0] data;
        integer timeout;
        begin
            // Wait for FIFO to not be full
            timeout = 0;
            while (full && timeout < 100) begin
                @(posedge wr_clk);
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_READ] Timeout waiting for FIFO to not be full");
            end
            
            @(negedge wr_clk);
            wr_en = 1;
            wr_data = data;
            @(posedge wr_clk);
            #1;
            if (full) begin
                $fatal(1, "FAIL: [REQ_READ] FIFO full when writing expected data");
            end
            mem_model[wr_ptr_model] = data;
            wr_ptr_model = (wr_ptr_model + 1) % DP;
            fifo_count = fifo_count + 1;
            wr_en = 0;
            wr_data = 0;
        end
    endtask
    
    // Task: Read data from FIFO and check
    task read_fifo;
        input [W-1:0] expected;
        integer timeout;
        begin
            // Wait for FIFO to not be empty
            wait_not_empty();
            
            @(negedge rd_clk);
            rd_en = 1;
            @(posedge rd_clk);
            #1;
            
            // Wait for read data to settle (RD_FAST=1 means registered output)
            // Need to wait for synchronization and registered output
            timeout = 0;
            while (timeout < 10) begin
                @(posedge rd_clk);
                timeout = timeout + 1;
                if (!empty && rd_data === expected) begin
                    break;
                end
            end
            
            if (empty) begin
                $fatal(1, "FAIL: [REQ_READ] FIFO empty when reading expected data");
            end
            if (rd_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ] Read data mismatch: expected %0h, got %0h", expected, rd_data);
            end
            
            rd_ptr_model = (rd_ptr_model + 1) % DP;
            fifo_count = fifo_count - 1;
            rd_en = 0;
        end
    endtask
    
    // Task: Check FIFO state
    task check_state;
        input expected_empty;
        input expected_full;
        integer timeout;
        begin
            // Wait for state to settle
            timeout = 0;
            while (timeout < 20) begin
                @(posedge rd_clk);
                timeout = timeout + 1;
                if (empty === expected_empty && full === expected_full) begin
                    break;
                end
            end
            
            if (empty !== expected_empty) begin
                $fatal(1, "FAIL: [REQ_READ] Empty mismatch: expected %0b, got %0b", expected_empty, empty);
            end
            if (full !== expected_full) begin
                $fatal(1, "FAIL: [REQ_READ] Full mismatch: expected %0b, got %0b", expected_full, full);
            end
        end
    endtask
    
    // Test 1: read_enabled - Basic read after write
    task test_read_enabled;
        begin
            $display("Testing read_enabled...");
            reset_fifo();
            
            // Write 3 values
            write_fifo(8'h11);
            write_fifo(8'h22);
            write_fifo(8'h33);
            
            // Read and verify in order
            read_fifo(8'h11);
            read_fifo(8'h22);
            read_fifo(8'h33);
            
            check_state(1'b1, 1'b0); // Should be empty
        end
    endtask
    
    // Test 2: read_disabled - No read when rd_en is low
    task test_read_disabled;
        begin
            $display("Testing read_disabled...");
            reset_fifo();
            
            // Write one value
            write_fifo(8'hAA);
            
            // Try to read with rd_en low
            @(negedge rd_clk);
            rd_en = 0;
            @(posedge rd_clk);
            #10;
            
            // Data should still be available
            if (empty) begin
                $fatal(1, "FAIL: [REQ_READ] FIFO incorrectly empty when read disabled");
            end
            
            // Now read with rd_en high
            read_fifo(8'hAA);
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 3: read_zero - Read zero value
    task test_read_zero;
        begin
            $display("Testing read_zero...");
            reset_fifo();
            
            // Write zero value
            write_fifo(8'h00);
            
            // Read and verify zero
            read_fifo(8'h00);
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 4: read_nonzero - Read non-zero values
    task test_read_nonzero;
        begin
            $display("Testing read_nonzero...");
            reset_fifo();
            
            // Write various non-zero values
            write_fifo(8'h01);
            write_fifo(8'h7F);
            write_fifo(8'h80);
            write_fifo(8'hFF);
            
            // Read and verify all
            read_fifo(8'h01);
            read_fifo(8'h7F);
            read_fifo(8'h80);
            read_fifo(8'hFF);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 5: read_last_address - Read from last memory location
    task test_read_last_address;
        begin
            $display("Testing read_last_address...");
            reset_fifo();
            
            // Fill FIFO completely
            for (i = 0; i < DP; i = i + 1) begin
                write_fifo(i[W-1:0]);
            end
            
            // Read all values, including from last address
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(i[W-1:0]);
            end
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 6: Read after wrap-around
    task test_read_wrap;
        begin
            $display("Testing read_wrap...");
            reset_fifo();
            
            // Write and read to cause wrap
            for (i = 0; i < DP; i = i + 1) begin
                write_fifo(8'hA0 + i[W-1:0]);
            end
            
            // Read all
            for (i = 0; i < DP; i = i + 1) begin
                read_fifo(8'hA0 + i[W-1:0]);
            end
            
            // Write again after wrap
            write_fifo(8'h10);
            write_fifo(8'h20);
            
            // Read back
            read_fifo(8'h10);
            read_fifo(8'h20);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 7: Read while writing (concurrent operation)
    task test_read_write_concurrent;
        begin
            $display("Testing read_write_concurrent...");
            reset_fifo();
            
            // Write initial data
            write_fifo(8'h11);
            write_fifo(8'h22);
            write_fifo(8'h33);
            
            // Read one and write one concurrently
            fork
                begin
                    read_fifo(8'h11);
                end
                begin
                    write_fifo(8'h44);
                end
            join
            
            // Read remaining
            read_fifo(8'h22);
            read_fifo(8'h33);
            read_fifo(8'h44);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 8: Read when FIFO is full
    task test_read_when_full;
        begin
            $display("Testing read_when_full...");
            reset_fifo();
            
            // Fill FIFO
            for (i = 0; i < DP; i = i + 1) begin
                write_fifo(8'h50 + i[W-1:0]);
            end
            
            // Check full
            check_state(1'b0, 1'b1);
            
            // Read one
            read_fifo(8'h50);
            
            // Should not be full anymore
            check_state(1'b0, 1'b0);
        end
    endtask
    
    // Test 9: Read data integrity with random values
    task test_read_data_integrity;
        reg [W-1:0] test_data [0:15];
        begin
            $display("Testing read_data_integrity...");
            reset_fifo();
            
            // Generate test data
            for (i = 0; i < 16; i = i + 1) begin
                test_data[i] = $urandom;
            end
            
            // Write all data
            for (i = 0; i < 16; i = i + 1) begin
                write_fifo(test_data[i]);
            end
            
            // Read and verify all
            for (i = 0; i < 16; i = i + 1) begin
                read_fifo(test_data[i]);
            end
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Test 10: Read pointer advancement check
    task test_read_pointer_advance;
        begin
            $display("Testing read_pointer_advance...");
            reset_fifo();
            
            // Write 2 values
            write_fifo(8'h01);
            write_fifo(8'h02);
            
            // Read first value
            read_fifo(8'h01);
            
            // Write another value
            write_fifo(8'h03);
            
            // Read remaining values - verifies pointer advanced correctly
            read_fifo(8'h02);
            read_fifo(8'h03);
            
            check_state(1'b1, 1'b0);
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_READ tests...");
        
        test_read_enabled();
        test_read_disabled();
        test_read_zero();
        test_read_nonzero();
        test_read_last_address();
        test_read_wrap();
        test_read_write_concurrent();
        test_read_when_full();
        test_read_data_integrity();
        test_read_pointer_advance();
        
        $display("PASS: [REQ_READ]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_READ] Testbench timeout");
    end
    
endmodule
