`timescale 1ns/1ps

module tb_REQ_DATA_SHIFT_OUT;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    logic [8:0] expected_td;
    logic [7:0] expected_rd;
    logic expected_mosi;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT
    task reset_dut();
        Rst = 1;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        @(posedge Clk);
        #1;
        Rst = 0;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for SS assertion with timeout
    task wait_ss_low();
        integer timeout_cnt;
        timeout_cnt = 0;
        while (SS !== 0) begin
            @(posedge Clk);
            timeout_cnt++;
            if (timeout_cnt > 1000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Timeout waiting for SS low");
            end
        end
        #1;
    endtask
    
    // Task to wait for SS deassertion with timeout
    task wait_ss_high();
        integer timeout_cnt;
        timeout_cnt = 0;
        while (SS !== 1) begin
            @(posedge Clk);
            timeout_cnt++;
            if (timeout_cnt > 2000) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Timeout waiting for SS high");
            end
        end
        #1;
    endtask
    
    // Task to check MOSI during transmission
    task check_mosi_shift(input logic lsb_first, input logic [8:0] data);
        integer i;
        integer bit_cnt;
        logic [8:0] expected_osr;
        logic expected_bit;
        logic mosi_sampled;
        logic prev_sck;
        logic sck_edge_detected;
        integer wait_cnt;
        
        expected_osr = data;
        bit_cnt = 0;
        
        // Wait for SS low to start transmission
        wait_ss_low();
        
        // Check each bit during transmission
        for (i = 0; i < 9; i++) begin
            // Wait for SCK edge to sample MOSI
            prev_sck = SCK;
            sck_edge_detected = 0;
            wait_cnt = 0;
            
            // Wait for SCK transition (either edge)
            while (!sck_edge_detected) begin
                @(posedge Clk);
                #1;
                if (SCK !== prev_sck) begin
                    sck_edge_detected = 1;
                end
                prev_sck = SCK;
                wait_cnt++;
                if (wait_cnt > 100) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Timeout waiting for SCK edge at bit %0d", i);
                end
            end
            
            // Sample MOSI after SCK edge settles
            #1;
            mosi_sampled = MOSI;
            
            // Determine expected MOSI based on shift direction
            if (lsb_first) begin
                expected_bit = expected_osr[0];
                expected_osr = expected_osr >> 1;
            end else begin
                expected_bit = expected_osr[8];
                expected_osr = expected_osr << 1;
            end
            
            // Check MOSI value
            if (mosi_sampled !== expected_bit) begin
                $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] MOSI mismatch at bit %0d: expected %b, got %b", i, expected_bit, mosi_sampled);
            end
            
            // Check if SS went high (transmission complete)
            if (SS === 1) begin
                // If we haven't checked all 9 bits, that's an error
                if (i < 8) begin
                    $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] SS deasserted early at bit %0d", i);
                end
                // Exit loop using flag
                i = 9;
            end
        end
        
        // Wait for transmission complete
        wait_ss_high();
    endtask
    
    // Test 1: LSB-first shift
    task test_lsb_first_shift();
        $display("  Testing LSB-first shift...");
        reset_dut();
        LSB = 1;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b101100101;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(1, TD);
        test_count++;
    endtask
    
    // Test 2: MSB-first shift
    task test_msb_first_shift();
        $display("  Testing MSB-first shift...");
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        TD = 9'b101100101;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(0, TD);
        test_count++;
    endtask
    
    // Test 3: MOSI LSB output specific pattern
    task test_mosi_lsb_output();
        logic [8:0] test_data;
        $display("  Testing MOSI LSB output...");
        reset_dut();
        LSB = 1;
        Mode = 2'b00;
        Rate = 3'b001;
        test_data = 9'b000000001;
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(1, test_data);
        test_count++;
    endtask
    
    // Test 4: MOSI MSB output specific pattern
    task test_mosi_msb_output();
        logic [8:0] test_data;
        $display("  Testing MOSI MSB output...");
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        test_data = 9'b100000000;
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(0, test_data);
        test_count++;
    endtask
    
    // Test 5: MOSI LSB zero
    task test_mosi_lsb_zero();
        logic [8:0] test_data;
        $display("  Testing MOSI LSB zero...");
        reset_dut();
        LSB = 1;
        Mode = 2'b00;
        Rate = 3'b001;
        test_data = 9'b111111110;
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(1, test_data);
        test_count++;
    endtask
    
    // Test 6: MOSI MSB zero
    task test_mosi_msb_zero();
        logic [8:0] test_data;
        $display("  Testing MOSI MSB zero...");
        reset_dut();
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        test_data = 9'b011111111;
        TD = test_data;
        DAV = 1;
        @(posedge Clk);
        #1;
        DAV = 0;
        
        check_mosi_shift(0, test_data);
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_DATA_SHIFT_OUT tests...");
        
        // Run all tests
        test_lsb_first_shift();
        test_msb_first_shift();
        test_mosi_lsb_output();
        test_mosi_msb_output();
        test_mosi_lsb_zero();
        test_mosi_msb_zero();
        
        // All tests passed
        $display("PASS: [REQ_DATA_SHIFT_OUT]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_OUT] Testbench timeout");
    end

endmodule
