`timescale 1ns/1ps

module tb_REQ_WB_STALL;
    // Parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;
    
    // DUT signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;
    
    // Testbench control
    integer errors;
    integer test_count;
    
    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk;
    end
    
    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );
    
    // Task to perform a Wishbone write
    task wb_write(input reg [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            i_wb_data = 0;
        end
    endtask
    
    // Task to perform a Wishbone read
    task wb_read(output reg [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 0;
            i_wb_data = 0;
            @(posedge i_clk);
            @(negedge i_clk);
            data = o_wb_data;
            i_wb_cyc = 0;
            i_wb_stb = 0;
        end
    endtask
    
    // Task to check stall signal
    task check_stall(input [255:0] context);
        begin
            if (o_wb_stall !== 0) begin
                $fatal(1, "FAIL: [REQ_WB_STALL] Stall signal asserted during %0s", context);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        i_rst = 0;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;
        errors = 0;
        test_count = 0;
        
        // Reset the DUT
        @(negedge i_clk);
        i_rst = 1;
        @(negedge i_clk);
        i_rst = 0;
        @(negedge i_clk);
        
        // Test 1: Check stall is deasserted after reset
        check_stall("reset state");
        test_count = test_count + 1;
        
        // Test 2: Check stall during idle state
        repeat (5) begin
            @(negedge i_clk);
            check_stall("idle state");
        end
        test_count = test_count + 1;
        
        // Test 3: Check stall during write operation
        wb_write(32'h00000010);
        check_stall("write operation");
        test_count = test_count + 1;
        
        // Test 4: Check stall during read operation
        begin
            reg [BW-1:0] read_data;
            wb_read(read_data);
            check_stall("read operation");
        end
        test_count = test_count + 1;
        
        // Test 5: Check stall during multiple back-to-back operations
        begin
            integer i;
            reg [BW-1:0] read_data;
            for (i = 0; i < 10; i = i + 1) begin
                wb_write(32'h00000020 + i);
                check_stall("back-to-back write");
                wb_read(read_data);
                check_stall("back-to-back read");
            end
        end
        test_count = test_count + 1;
        
        // Test 6: Check stall while timer is running
        begin
            // Start the timer
            wb_write(32'h80000010); // Set reload value and enable auto-reload
            i_ce = 1;
            
            // Let timer run for several cycles
            repeat (20) begin
                @(negedge i_clk);
                check_stall("timer running");
            end
            
            // Stop timer
            i_ce = 0;
        end
        test_count = test_count + 1;
        
        // Test 7: Check stall during interrupt generation
        begin
            // Set timer to count down to zero quickly
            wb_write(32'h00000002); // Small value, no auto-reload
            i_ce = 1;
            
            // Wait for interrupt
            repeat (10) begin
                @(negedge i_clk);
                if (o_int) begin
                    check_stall("interrupt generation");
                    break;
                end
            end
            
            i_ce = 0;
        end
        test_count = test_count + 1;
        
        // Test 8: Check stall during simultaneous bus and timer operations
        begin
            reg [BW-1:0] read_data;
            i_ce = 1;
            wb_write(32'h00000005);
            check_stall("bus write while timer running");
            wb_read(read_data);
            check_stall("bus read while timer running");
            i_ce = 0;
        end
        test_count = test_count + 1;
        
        // Test 9: Check stall with various data patterns
        begin
            reg [BW-1:0] test_data;
            integer i;
            
            // Test with all zeros
            test_data = 32'h00000000;
            wb_write(test_data);
            check_stall("write all zeros");
            
            // Test with all ones
            test_data = 32'hFFFFFFFF;
            wb_write(test_data);
            check_stall("write all ones");
            
            // Test with alternating pattern
            test_data = 32'hAAAAAAAA;
            wb_write(test_data);
            check_stall("write alternating pattern");
            
            // Test with random patterns
            for (i = 0; i < 5; i = i + 1) begin
                test_data = $random;
                wb_write(test_data);
                check_stall("write random pattern");
            end
        end
        test_count = test_count + 1;
        
        // Test 10: Check stall during continuous operation
        begin
            integer i;
            reg [BW-1:0] read_data;
            i_ce = 1;
            
            // Perform many operations while timer runs
            for (i = 0; i < 50; i = i + 1) begin
                wb_write(32'h00000001);
                check_stall("continuous operation write");
                wb_read(read_data);
                check_stall("continuous operation read");
            end
            
            i_ce = 0;
        end
        test_count = test_count + 1;
        
        // Final check after all operations
        @(negedge i_clk);
        check_stall("final state");
        
        // Report results
        $display("PASS: [REQ_WB_STALL]");
        $finish;
    end
    
    // Monitor for unexpected stall assertions
    always @(posedge o_wb_stall) begin
        $fatal(1, "FAIL: [REQ_WB_STALL] Stall signal asserted unexpectedly");
    end
    
endmodule
