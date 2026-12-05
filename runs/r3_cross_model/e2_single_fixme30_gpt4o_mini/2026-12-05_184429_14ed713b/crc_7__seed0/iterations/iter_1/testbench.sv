module tb_CRC_7;

  // Parameters
  reg BITVAL;
  reg Enable;
  reg CLK;
  reg RST;
  wire [6:0] CRC;

  // Instantiate the DUT
  CRC_7 dut (
    .BITVAL(BITVAL),
    .Enable(Enable),
    .CLK(CLK),
    .RST(RST),
    .CRC(CRC)
  );

  // Clock generation
  initial begin
    CLK = 0;
    forever #5 CLK = ~CLK; // 10 time units clock period
  end

  // Test procedure
  initial begin
    // Test reset behavior
    RST = 1; Enable = 0; BITVAL = 0; #10;
    if (CRC !== 7'b0000000) $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC should be 0 after reset");

    // Test reset with enable
    RST = 1; Enable = 1; BITVAL = 0; #10;
    if (CRC !== 7'b0000000) $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC should be 0 after reset with enable");

    // Test reset with BITVAL
    RST = 1; Enable = 0; BITVAL = 1; #10;
    if (CRC !== 7'b0000000) $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC should be 0 after reset with BITVAL");

    // Clear reset
    RST = 0; #10;

    // Test enable gating with BITVAL = 0
    Enable = 0; BITVAL = 0; #10;
    if (CRC !== 7'b0000000) $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC should retain value 0 when disabled with BITVAL 0");

    // Test enable gating with BITVAL = 1
    Enable = 0; BITVAL = 1; #10;
    if (CRC !== 7'b0000000) $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC should retain value 0 when disabled with BITVAL 1");

    // Test enable gating with non-zero CRC
    Enable = 1; BITVAL = 1; #10; // Update CRC
    Enable = 0; #10;
    if (CRC === 7'b0000000) $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC should retain non-zero value when disabled");

    // Test feedback computation
    Enable = 1; BITVAL = 0; #10; // Update CRC
    if (CRC[6] !== 1'b0) $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: Feedback computation failed with BITVAL 0");
    
    Enable = 1; BITVAL = 1; #10; // Update CRC
    #10; // Wait for the next clock edge
    if (CRC[6] !== 1'b1) $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: Feedback computation failed with BITVAL 1");

    // Test shift operation
    Enable = 1; BITVAL = 0; #10; // Update CRC
    #10; // Wait for the next clock edge
    // Check that CRC retains its previous value
    reg [6:0] prev_crc = CRC; // Store previous CRC value
    Enable = 1; BITVAL = 0; #10; // Shift operation with BITVAL 0
    #10; // Wait for the next clock edge
    if (CRC !== prev_crc) $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift operation failed with BITVAL 0");

    Enable = 1; BITVAL = 1; #10; // Update CRC
    #10; // Wait for the next clock edge
    if (CRC[5:0] !== (prev_crc[5:0] + 1'b1)) $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift operation failed with BITVAL 1");

    // Test XOR feedback update
    Enable = 1; BITVAL = 1; #10; // Update CRC
    #10; // Wait for the next clock edge
    if (CRC[3] !== (CRC[2] ^ 1'b1)) $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: XOR feedback update failed with BITVAL 1");
    
    Enable = 1; BITVAL = 0; #10; // Update CRC
    #10; // Wait for the next clock edge
    if (CRC[3] !== (CRC[2] ^ 1'b0)) $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: XOR feedback update failed with BITVAL 0");

    // Final check
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
