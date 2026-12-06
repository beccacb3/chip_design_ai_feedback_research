module tb_REQ_FRAME_COMPLETION;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE;
    wire [7:0] RD;
    wire SS, SCK, MOSI;
    
    // Testbench control
    integer test_count = 0;
    integer sck_edges;
    reg fre_seen;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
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
        begin
            Rst = 1;
            Clk = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0;
            TD = 9'b0;
            MISO = 0;
            #(CLK_PERIOD);
            Rst = 0;
            #(CLK_PERIOD);
        end
    endtask
    
    // Task to wait for SS to go low (start of frame)
    task wait_for_ss_low();
        integer wait_count;
        begin
            wait_count = 0;
            while (SS !== 0 && wait_count < 100) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 100) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS never asserted low");
            end
        end
    endtask
    
    // Task to wait for frame completion and check FRE
    task check_frame_completion();
        integer wait_count;
        begin
            // Count SCK edges to detect 8-bit frame completion
            sck_edges = 0;
            fre_seen = 0;
            wait_count = 0;
            
            // Wait for frame completion (8 SCK edges for 8 bits)
            while (sck_edges < 8 && wait_count < 200) begin
                @(posedge SCK);
                sck_edges = sck_edges + 1;
                // Check FRE at each SCK edge
                #1;
                if (FRE === 1) begin
                    fre_seen = 1;
                end
                wait_count = wait_count + 1;
            end
            
            if (wait_count >= 200) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Frame did not complete within expected time");
            end
            
            // Check FRE was asserted during frame completion
            if (!fre_seen) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted during frame completion");
            end
        end
    endtask
    
    // Task to check SS deassertion after frame
    task check_ss_deasserted();
        integer wait_count;
        begin
            wait_count = 0;
            while (SS !== 1 && wait_count < 50) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 50) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame");
            end
        end
    endtask
    
    // Task to check FWE assertion
    task check_fwe_asserted();
        integer wait_count;
        begin
            wait_count = 0;
            while (FWE !== 1 && wait_count < 50) begin
                @(posedge Clk);
                wait_count = wait_count + 1;
            end
            if (wait_count >= 50) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame");
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data();
        begin
            $display("Starting test: frame_complete_with_data");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b1_10101010; // 9-bit data with read/write bit
            MISO = 1; // Provide some data on MISO
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE asserted
            check_fwe_asserted();
            
            test_count = test_count + 1;
            $display("Test frame_complete_with_data passed");
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data();
        begin
            $display("Starting test: frame_complete_no_data");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 0; // No data available
            TD = 9'b0;
            MISO = 0;
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low (frame should still start)
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Check FWE asserted
            check_fwe_asserted();
            
            test_count = test_count + 1;
            $display("Test frame_complete_no_data passed");
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted();
        begin
            $display("Starting test: ss_deasserted");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b001;
            DAV = 1;
            TD = 9'b1_01010101;
            MISO = 0;
            
            // Start frame
            @(posedge Clk);
            #1;
            
            // Wait for SS to go low
            wait_for_ss_low();
            
            // Check frame completion and FRE
            check_frame_completion();
            
            // Check SS deasserted
            check_ss_deasserted();
            
            // Verify SS remains high after frame
            #(CLK_PERIOD);
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not staying high after frame");
            end
            
            test_count = test_count + 1;
            $display("Test ss_deasserted passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'b0;
        MISO = 0;
        
        // Run tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        
        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Testbench timeout");
    end
    
endmodule
